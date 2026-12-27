extends Node3D
## LOS 6 EFECTOS de Darrin, adaptados honesto a un interior de tren
## nocturno en gl_compatibility y gama baja (suelo: Tecno Spark Go 2023):
##  1. Geometría procedural: escombros, telarañas de hilos, manchas de
##     óxido y tablones generados por código (semilla fija) en los 6
##     vagones y la estación, con colisión donde aplica (montones y
##     tablones) y NUNCA en el pasillo (borde interior ≥ 0,89 m).
##  2. Texturas PBR: normal/roughness/metallic derivados proceduralmente
##     de los albedos existentes (herramientas/generar_pbr.py, ≤512 px).
##  3. Dispersión atmosférica: fog de profundidad del Environment (la
##     niebla volumétrica real no existe en gl_compatibility) + haces de
##     luz de ventana baratos (quads aditivos con degradado).
##  4. Nubes volumétricas: capas suaves con ruido fbm en shader tras los
##     cristales y bancos de niebla bajo el techo de la estación
##     (billboards baratos, no raymarching: eso no corre en gama baja).
##  5. Partículas GPU: GPUParticles3D de polvo, humo y chispas, con
##     amount por calidad y solo emitiendo cerca del jugador.
##  6. Desenfoque de movimiento: post-proceso de pantalla de 5 muestras
##     según la velocidad angular de la cámara (solo FLUIDA/ALTA).
## Todo escala por scripts/calidad.gd y la red FPS apaga EFECTOS antes
## que contenido (aplicar_seguridad). Sin tocar gameplay ni controles.

const Calidad := preload("res://scripts/calidad.gd")

const PASO := 13.2
const LARGO := 12.0
const N_VAGONES := 6
const OX := 120.0  # origen x de la estación (parte2.gd)

var juego: Node
var conteos := {"escombros": 0, "telaranas": 0, "oxido": 0, "tablones": 0,
	"colisiones_geo": 0, "nubes": 0, "haces": 0, "emisores_gpu": 0}
var pasillo_borde_min := 99.0  # |x| mínimo que invade una colisión nueva

var _env: Environment
var _mats_pbr: Array = []
var _geo_extra: Node3D
var _nubes: Array = []
var _nube_mats: Array = []
var _haces: Array = []
var _hace_mats: Array = []
var _emisores: Array = []
var _calidad := "FLUIDA"
var _seguridad := 0
var _rng := RandomNumberGenerator.new()

# motion blur
var _blur_rect: ColorRect
var _blur_mat: ShaderMaterial
var _blur_fuerza := 0.0
var _blur_dir := Vector2.ZERO
var _yaw_prev := 0.0
var _pitch_prev := 0.0
var _blur_forzado := -1.0  # gancho de captura/demo
var _t_prox := 0.0

const SHADER_NUBE := """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, blend_mix;
uniform float intensidad : hint_range(0.0, 1.0) = 0.5;
uniform float semilla = 0.0;
uniform vec4 tinte : source_color = vec4(0.48, 0.55, 0.68, 1.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x),
			mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.55;
	for (int i = 0; i < 3; i++) { v += a * ruido(p); p = p * 2.13 + 7.7; a *= 0.5; }
	return v;
}
void fragment() {
	vec2 uv = UV;
	float borde = smoothstep(0.0, 0.38, uv.x) * smoothstep(1.0, 0.62, uv.x)
			* smoothstep(0.0, 0.42, uv.y) * smoothstep(1.0, 0.58, uv.y);
	float n = fbm(uv * vec2(3.2, 2.1) + vec2(TIME * 0.014 + semilla * 3.1, semilla * 1.7));
	float a = smoothstep(0.40, 0.80, n) * borde * intensidad;
	ALBEDO = tinte.rgb;
	ALPHA = a;
}
"""

const SHADER_HAZ := """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, blend_add;
uniform float intensidad : hint_range(0.0, 1.0) = 0.5;
uniform float vertical = 0.0;
uniform vec4 tinte : source_color = vec4(0.55, 0.66, 0.85, 1.0);
void fragment() {
	float borde = smoothstep(0.0, 0.30, UV.y) * smoothstep(1.0, 0.70, UV.y);
	float a_lo_largo = sin(UV.x * 3.14159);
	float desde_arriba = pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.6);
	float grad = mix(a_lo_largo * borde, desde_arriba * smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x), vertical);
	ALBEDO = tinte.rgb;
	ALPHA = grad * intensidad;
}
"""

const SHADER_BLUR := """
shader_type canvas_item;
uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 direccion = vec2(0.0, 0.0);
uniform float fuerza = 0.0;
void fragment() {
	vec2 d = direccion * fuerza * 0.012;
	vec4 c = texture(pantalla, SCREEN_UV);
	c += texture(pantalla, SCREEN_UV + d);
	c += texture(pantalla, SCREEN_UV - d);
	c += texture(pantalla, SCREEN_UV + d * 2.0);
	c += texture(pantalla, SCREEN_UV - d * 2.0);
	COLOR = c / 5.0;
}
"""

# ------------------------------------------------------------ PBR (2)
## Registra un material con albedo existente y le cuelga los mapas PBR
## generados (si existen para ese nombre). La calidad decide si la
## normal se usa: en BAJA se apaga (una muestra de textura menos).
func registrar_pbr(mat: StandardMaterial3D, nombre: String, metal_max := 0.55) -> void:
	var ruta_n := "res://textures/pbr/%s_normal.png" % nombre
	if not ResourceLoader.exists(ruta_n):
		return
	mat.normal_enabled = true
	mat.normal_texture = load(ruta_n) as Texture2D
	mat.normal_scale = 0.8
	var ruta_r := "res://textures/pbr/%s_rough.png" % nombre
	if ResourceLoader.exists(ruta_r):
		mat.roughness_texture = load(ruta_r) as Texture2D
		mat.roughness = 1.0  # el mapa ya trae el valor absoluto
	var ruta_m := "res://textures/pbr/%s_metal.png" % nombre
	if metal_max > 0.0 and ResourceLoader.exists(ruta_m):
		mat.metallic_texture = load(ruta_m) as Texture2D
		# el mapa manda (óxido bajo, acero alto) con techo: a 1.0 todo
		# se vuelve espejo azulado en gama baja y mata el difuso
		mat.metallic = metal_max
	mat.texture_repeat = true
	_mats_pbr.append(mat)

# ------------------------------------------------- ambiente / niebla (3)
func configurar_ambiente(env: Environment) -> void:
	_env = env
	# Dispersión atmosférica barata: fog de profundidad. La niebla
	# VOLUMÉTRICA de Godot no existe en gl_compatibility (solo
	# Forward+), así que no se finge: esto + haces + polvo es la versión
	# honesta que corre en el Tecno.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.15, 0.18, 0.25)
	env.fog_light_energy = 0.6
	env.fog_sky_affect = 0.0
	env.fog_depth_begin = 5.5
	env.fog_depth_end = 26.0
	env.fog_depth_curve = 1.15

# ------------------------------------------------------------ construir
func construir() -> void:
	_rng.seed = 20261226  # semilla fija: el tren amanece igual siempre
	_geo_extra = Node3D.new()
	_geo_extra.name = "GeoProceduralExtra"
	add_child(_geo_extra)
	_construir_geometria()
	_construir_nubes_y_haces()
	_construir_particulas_gpu()
	_construir_motion_blur()

# ------------------------------------------- 1 · geometría procedural
func _mat_color(c: Color, rug := 0.95, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rug
	m.metallic = metal
	return m

func _multimesh(padre: Node3D, malla: Mesh, mat: Material,
		trans: Array, colores: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malla
	mm.instance_count = trans.size()
	for i in range(trans.size()):
		mm.set_instance_transform(i, trans[i])
		mm.set_instance_color(i, colores[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mmi)
	return mmi

func _tr(pos: Vector3, euler: Vector3, escala: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(euler).scaled(escala), pos)

func _tr_basis(pos: Vector3, base: Basis, escala: Vector3) -> Transform3D:
	return Transform3D(base.scaled(escala), pos)

func _colision(pos: Vector3, tam: Vector3, en_tren := true) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = tam
	cs.shape = bs
	sb.add_child(cs)
	sb.position = pos
	add_child(sb)
	conteos["colisiones_geo"] += 1
	if en_tren:
		pasillo_borde_min = minf(pasillo_borde_min, absf(pos.x) - tam.x * 0.5)

func _construir_geometria() -> void:
	var mat_escombro := _mat_color(Color(1, 1, 1), 1.0)
	mat_escombro.vertex_color_use_as_albedo = true  # tono por instancia
	registrar_pbr(mat_escombro, "oxido", 0.0)
	var mat_oxido := StandardMaterial3D.new()
	mat_oxido.albedo_texture = load("res://textures/oxido.png") as Texture2D
	mat_oxido.albedo_color = Color(0.85, 0.8, 0.75)
	mat_oxido.vertex_color_use_as_albedo = true
	registrar_pbr(mat_oxido, "oxido", 0.45)
	var mat_madera := _mat_color(Color(1, 1, 1), 0.92)
	mat_madera.vertex_color_use_as_albedo = true
	registrar_pbr(mat_madera, "puerta", 0.0)

	var caja := BoxMesh.new()
	caja.size = Vector3.ONE
	var disco := CylinderMesh.new()
	disco.top_radius = 0.5
	disco.bottom_radius = 0.5
	disco.height = 1.0
	disco.radial_segments = 9
	disco.rings = 1

	# listas base (siempre) y extra (FLUIDA/ALTA; BAJA las esconde)
	var esc_b: Array = []; var esc_bc: Array = []
	var esc_e: Array = []; var esc_ec: Array = []
	var oxi_b: Array = []; var oxi_bc: Array = []
	var oxi_e: Array = []; var oxi_ec: Array = []
	var tab_b: Array = []; var tab_bc: Array = []
	var tab_e: Array = []; var tab_ec: Array = []
	var webs_b: Array = []
	var webs_e: Array = []

	var tonos_esc := [Color(0.32, 0.29, 0.26), Color(0.42, 0.36, 0.30),
		Color(0.25, 0.23, 0.22), Color(0.48, 0.32, 0.20), Color(0.36, 0.33, 0.30)]
	var tonos_oxi := [Color(0.75, 0.62, 0.52), Color(0.85, 0.70, 0.55),
		Color(0.65, 0.55, 0.48)]
	var tonos_tab := [Color(0.42, 0.30, 0.18), Color(0.36, 0.25, 0.15),
		Color(0.48, 0.36, 0.22)]

	# ---- los 6 vagones: todo pegado a paredes/asientos, pasillo libre
	for v in range(N_VAGONES):
		var z0 := v * PASO
		for i in range(34):
			var lado := -1.0 if i % 2 == 0 else 1.0
			var pos := Vector3(lado * _rng.randf_range(0.94, 1.30),
				_rng.randf_range(0.02, 0.07), z0 + _rng.randf_range(0.4, 11.6))
			var esc := Vector3(_rng.randf_range(0.05, 0.24),
				_rng.randf_range(0.03, 0.13), _rng.randf_range(0.05, 0.28))
			var tr := _tr(pos, Vector3(_rng.randf_range(-0.4, 0.4),
				_rng.randf() * TAU, _rng.randf_range(-0.4, 0.4)), esc)
			if i < 16:
				esc_b.append(tr); esc_bc.append(tonos_esc[_rng.randi() % 5])
			else:
				esc_e.append(tr); esc_ec.append(tonos_esc[_rng.randi() % 5])
			conteos["escombros"] += 1
		# montones con colisión (uno por lado, bajo el banco)
		for lado in [-1.0, 1.0]:
			var zp := z0 + _rng.randf_range(3.0, 9.5)
			for i in range(6):
				var pos := Vector3(lado * _rng.randf_range(1.0, 1.26),
					0.05 + 0.05 * (i % 3), zp + _rng.randf_range(-0.3, 0.3))
				esc_b.append(_tr(pos, Vector3(0, _rng.randf() * TAU, 0),
					Vector3(_rng.randf_range(0.16, 0.34), 0.11,
						_rng.randf_range(0.16, 0.36))))
				esc_bc.append(tonos_esc[_rng.randi() % 5])
				conteos["escombros"] += 1
			_colision(Vector3(lado * 1.13, 0.15, zp), Vector3(0.48, 0.30, 0.78))
		# manchas de óxido: suelo junto a asientos y pared baja
		for i in range(16):
			var lado := -1.0 if i % 2 == 0 else 1.0
			var tr: Transform3D
			if i % 3 == 2:
				tr = _tr(Vector3(lado * 1.383, _rng.randf_range(0.25, 1.05),
						z0 + _rng.randf_range(0.5, 11.5)),
					Vector3(0, 0, PI / 2),
					Vector3(_rng.randf_range(0.3, 0.8), 0.012,
						_rng.randf_range(0.3, 0.8)))
			else:
				tr = _tr(Vector3(lado * _rng.randf_range(0.66, 1.28), 0.008,
						z0 + _rng.randf_range(0.4, 11.6)),
					Vector3(0, _rng.randf() * TAU, 0),
					Vector3(_rng.randf_range(0.3, 0.9), 0.012,
						_rng.randf_range(0.3, 0.9)))
			if i < 8:
				oxi_b.append(tr); oxi_bc.append(tonos_oxi[_rng.randi() % 3])
			else:
				oxi_e.append(tr); oxi_ec.append(tonos_oxi[_rng.randi() % 3])
			conteos["oxido"] += 1
		# tablones apoyados en la pared (lejos de botones y cartel)
		for k in range(3):
			var lado := 1.0 if (v + k) % 2 == 0 else -1.0
			var zt: float = z0 + [0.75, 4.45, 8.15][k] + _rng.randf_range(-0.2, 0.2)
			if lado > 0.0 and k == 0:
				zt = z0 + 11.15  # el cartel vive en la derecha al entrar
			# apoyado de verdad: base fuera, punta contra la pared
			var inclinacion := Basis.from_euler(Vector3(0, PI / 2, 0)) \
				* Basis.from_euler(Vector3(-lado * _rng.randf_range(0.16, 0.28), 0, 0))
			var tr := _tr_basis(Vector3(lado * 1.28, 0.66, zt),
				inclinacion, Vector3(0.17, 1.45, 0.035))
			if k < 2:
				tab_b.append(tr); tab_bc.append(tonos_tab[_rng.randi() % 3])
				_colision(Vector3(lado * 1.31, 0.55, zt),
					Vector3(0.14, 1.1, 0.24))
			else:
				tab_e.append(tr); tab_ec.append(tonos_tab[_rng.randi() % 3])
			conteos["tablones"] += 1
		# un tablón cruzado sobre la esquina alta de una ventana
		var lado_v := -1.0 if v % 2 == 0 else 1.0
		tab_e.append(_tr(Vector3(lado_v * 1.36, 2.02, z0 + 6.2),
			Vector3(0, PI / 2, 0.5), Vector3(1.3, 0.15, 0.03)))
		tab_ec.append(tonos_tab[_rng.randi() % 3])
		conteos["tablones"] += 1
		# telarañas de hilos en esquinas del techo
		webs_b.append([Vector3(-1.28, 2.42, z0 + 0.55),
			Vector3(0.5, 0.7, 0), 0.52])
		webs_b.append([Vector3(1.28, 2.42, z0 + 11.45),
			Vector3(0.5, -0.7, 0), 0.52])
		webs_e.append([Vector3(1.30, 2.30, z0 + 4.0),
			Vector3(0.3, -PI / 2, 0), 0.42])
		webs_e.append([Vector3(-1.30, 2.30, z0 + 8.6),
			Vector3(0.3, PI / 2, 0), 0.42])
		conteos["telaranas"] += 4

	# ---- la estación y sus salas (parte 2, x ≈ 120)
	for i in range(70):
		var lado := -1.0 if i % 2 == 0 else 1.0
		var pos := Vector3(OX + lado * _rng.randf_range(5.1, 6.1),
			_rng.randf_range(0.02, 0.08), _rng.randf_range(-5.2, 17.2))
		if pos.x < OX - 4.6 and pos.z > 10.0 and pos.z < 14.0:
			continue  # taquilla y respirador: nada encima
		var tr := _tr(pos, Vector3(0, _rng.randf() * TAU, 0),
			Vector3(_rng.randf_range(0.07, 0.34), _rng.randf_range(0.04, 0.16),
				_rng.randf_range(0.07, 0.38)))
		if i < 34:
			esc_b.append(tr); esc_bc.append(tonos_esc[_rng.randi() % 5])
		else:
			esc_e.append(tr); esc_ec.append(tonos_esc[_rng.randi() % 5])
		conteos["escombros"] += 1
	for pila in [[OX - 5.7, -3.5], [OX + 5.7, 4.5], [OX + 5.7, 15.5],
			[OX - 5.7, 16.5]]:
		for i in range(7):
			esc_b.append(_tr(Vector3(pila[0] + _rng.randf_range(-0.3, 0.3),
					0.06 + 0.06 * (i % 3), pila[1] + _rng.randf_range(-0.35, 0.35)),
				Vector3(0, _rng.randf() * TAU, 0),
				Vector3(_rng.randf_range(0.2, 0.42), 0.13,
					_rng.randf_range(0.2, 0.44))))
			esc_bc.append(tonos_esc[_rng.randi() % 5])
			conteos["escombros"] += 1
		_colision(Vector3(pila[0], 0.18, pila[1]), Vector3(0.85, 0.36, 0.95), false)
	for i in range(26):
		var lado := -1.0 if i % 2 == 0 else 1.0
		var tr: Transform3D
		if i % 3 == 2:
			tr = _tr(Vector3(OX + lado * 6.38, _rng.randf_range(0.3, 2.6),
					_rng.randf_range(-5.0, 17.0)), Vector3(0, 0, PI / 2),
				Vector3(_rng.randf_range(0.5, 1.3), 0.012,
					_rng.randf_range(0.5, 1.3)))
		else:
			tr = _tr(Vector3(OX + _rng.randf_range(-5.8, 5.8), 0.008,
					_rng.randf_range(-5.2, 17.2)),
				Vector3(0, _rng.randf() * TAU, 0),
				Vector3(_rng.randf_range(0.5, 1.5), 0.012,
					_rng.randf_range(0.5, 1.5)))
		if i < 13:
			oxi_b.append(tr); oxi_bc.append(tonos_oxi[_rng.randi() % 3])
		else:
			oxi_e.append(tr); oxi_ec.append(tonos_oxi[_rng.randi() % 3])
		conteos["oxido"] += 1
	# tablones de la estación: apoyados en columnas/paredes y tirados
	for tab in [[OX - 4.2, 0.85, -1.55, 0.0], [OX + 4.2, 0.85, 6.45, 0.0],
			[OX - 6.25, 0.8, 8.0, PI / 2], [OX + 6.25, 0.8, 1.0, PI / 2]]:
		tab_b.append(_tr(Vector3(tab[0], tab[1], tab[2]),
			Vector3(0.24, tab[3], 0), Vector3(0.18, 1.8, 0.04)))
		tab_bc.append(tonos_tab[_rng.randi() % 3])
		_colision(Vector3(tab[0], 0.6, tab[2]), Vector3(0.3, 1.2, 0.3), false)
		conteos["tablones"] += 1
	for i in range(6):
		var lado := -1.0 if i % 2 == 0 else 1.0
		tab_e.append(_tr(Vector3(OX + lado * _rng.randf_range(4.8, 5.9), 0.03,
				_rng.randf_range(-4.0, 16.0)),
			Vector3(0, _rng.randf() * TAU, 0), Vector3(1.7, 0.045, 0.19)))
		tab_ec.append(tonos_tab[_rng.randi() % 3])
		conteos["tablones"] += 1
	# salas de la parte 2: laterales del vagón del agua y la cabina
	# (la claustrofobia se deja limpia: sus paredes se mueven)
	for i in range(22):
		var lado := -1.0 if i % 2 == 0 else 1.0
		var en_agua := i < 14
		var pos := Vector3(OX + lado * (1.18 if en_agua else 2.05), 0.04,
			_rng.randf_range(19.0, 31.0) if en_agua else _rng.randf_range(47.0, 55.0))
		if not en_agua and absf(pos.z - 54.6) < 1.0:
			pos.z = 49.0  # lejos de la consola del conductor
		esc_e.append(_tr(pos, Vector3(0, _rng.randf() * TAU, 0),
			Vector3(_rng.randf_range(0.06, 0.2), 0.07,
				_rng.randf_range(0.06, 0.24))))
		esc_ec.append(tonos_esc[_rng.randi() % 5])
		conteos["escombros"] += 1
	webs_b.append([Vector3(OX - 6.1, 4.15, -5.5), Vector3(0.5, 0.7, 0), 0.85])
	webs_b.append([Vector3(OX + 6.1, 4.15, 17.5), Vector3(0.5, -0.7, 0), 0.85])
	webs_b.append([Vector3(OX - 4.2, 4.0, 6.35), Vector3(0.4, 0.4, 0), 0.6])
	webs_e.append([Vector3(OX + 4.2, 4.0, -1.65), Vector3(0.4, -0.4, 0), 0.6])
	webs_e.append([Vector3(OX - 1.32, 2.42, 20.0), Vector3(0.4, PI / 2, 0), 0.45])
	webs_e.append([Vector3(OX + 2.3, 2.62, 55.6), Vector3(0.5, -0.7, 0), 0.55])
	conteos["telaranas"] += 6

	_multimesh(self, caja, mat_escombro, esc_b, esc_bc)
	_multimesh(_geo_extra, caja, mat_escombro, esc_e, esc_ec)
	_multimesh(self, disco, mat_oxido, oxi_b, oxi_bc)
	_multimesh(_geo_extra, disco, mat_oxido, oxi_e, oxi_ec)
	_multimesh(self, caja, mat_madera, tab_b, tab_bc)
	_multimesh(_geo_extra, caja, mat_madera, tab_e, tab_ec)
	_telaranas(self, webs_b)
	_telaranas(_geo_extra, webs_e)

## Telaraña procedural de hilos: radiales + arcos concéntricos con
## caída, como una sola malla de triángulos finos (un draw call).
func _telaranas(padre: Node3D, webs: Array) -> void:
	if webs.is_empty():
		return
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	for w in webs:
		var centro: Vector3 = w[0]
		var base := Basis.from_euler(w[1])
		var radio: float = w[2]
		var radiales := 8
		var anillos := [0.30, 0.55, 0.80, 1.0]
		var puntos := {}
		for a in range(radiales):
			var ang := TAU * float(a) / radiales
			var dir := Vector2(cos(ang), sin(ang))
			_hilo(verts, norms, centro, base, Vector2.ZERO,
				dir * radio, 0.007)
			for r in anillos:
				puntos[[a, r]] = dir * radio * r
		for r in anillos:
			for a in range(radiales):
				var p1: Vector2 = puntos[[a, r]]
				var p2: Vector2 = puntos[[(a + 1) % radiales, r]]
				var medio := (p1 + p2) * 0.5 * 0.93  # el arco cuelga
				_hilo(verts, norms, centro, base, p1, medio, 0.005)
				_hilo(verts, norms, centro, base, medio, p2, 0.005)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.80, 0.82, 0.86, 0.38)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)

func _hilo(verts: PackedVector3Array, norms: PackedVector3Array,
		centro: Vector3, base: Basis, a: Vector2, b: Vector2,
		ancho: float) -> void:
	var d := (b - a).normalized()
	var perp := Vector2(-d.y, d.x) * ancho * 0.5
	var esquinas := [a + perp, a - perp, b - perp, a + perp, b - perp, b + perp]
	for e in esquinas:
		verts.append(centro + base * Vector3(e.x, e.y, 0))
		norms.append(base * Vector3(0, 0, 1))

# --------------------------- 4 · nubes y 3 · haces de ventana
func _construir_nubes_y_haces() -> void:
	var sh_nube := Shader.new()
	sh_nube.code = SHADER_NUBE
	for s in range(4):
		var m := ShaderMaterial.new()
		m.shader = sh_nube
		m.set_shader_parameter("semilla", float(s) * 1.37)
		m.set_shader_parameter("intensidad", 0.5)
		_nube_mats.append(m)
	var sh_haz := Shader.new()
	sh_haz.code = SHADER_HAZ
	var mat_haz := ShaderMaterial.new()
	mat_haz.shader = sh_haz
	mat_haz.set_shader_parameter("intensidad", 0.16)
	mat_haz.set_shader_parameter("vertical", 0.0)
	_hace_mats.append(mat_haz)
	var mat_haz_v := ShaderMaterial.new()
	mat_haz_v.shader = sh_haz
	mat_haz_v.set_shader_parameter("intensidad", 0.13)
	mat_haz_v.set_shader_parameter("vertical", 1.0)
	mat_haz_v.set_shader_parameter("tinte", Color(0.85, 0.80, 0.66, 1))
	_hace_mats.append(mat_haz_v)

	# nubes tras cada cristal: capa suave a 1,5 cm del plano de ventana,
	# derivando con el ruido del shader (el tren nunca se detiene)
	for v in range(N_VAGONES):
		var z0 := v * PASO
		for k in range(3):
			var zv := z0 + 2.6 + k * 3.6
			for lado in [-1.0, 1.0]:
				var mi := MeshInstance3D.new()
				var q := QuadMesh.new()
				q.size = Vector2(1.46, 0.92)
				mi.mesh = q
				mi.material_override = _nube_mats[(v + k) % 4]
				mi.position = Vector3(lado * 1.370, 1.72, zv)
				mi.rotation.y = -PI / 2 * lado
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(mi)
				_nubes.append(mi)
				conteos["nubes"] += 1
		# dos haces de luz de luna/estación cruzando el vagón
		for k in [0, 2]:
			var lado := -1.0 if (v + k) % 2 == 0 else 1.0
			var mi := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(2.1, 0.85)
			mi.mesh = q
			mi.material_override = mat_haz
			mi.position = Vector3(lado * 0.62, 1.30, z0 + 2.6 + k * 3.6)
			mi.rotation_degrees = Vector3(0, lado * 52.0, lado * 26.0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			_haces.append(mi)
			conteos["haces"] += 1
	# bancos de niebla bajo el techo de la estación + haces de sus luces
	for i in range(6):
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(7.5, 4.5)
		mi.mesh = q
		mi.material_override = _nube_mats[i % 4]
		mi.position = Vector3(OX + _rng.randf_range(-1.5, 1.5),
			4.05 + 0.12 * (i % 3), -3.0 + i * 3.8)
		mi.rotation_degrees = Vector3(90, 0, _rng.randf_range(0, 40))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_nubes.append(mi)
		conteos["nubes"] += 1
	for luz_pos in [Vector3(OX, 2.35, 4), Vector3(OX, 2.35, 14),
			Vector3(OX, 1.55, 25), Vector3(OX, 1.55, 39)]:
		for rot in [0.0, PI / 2]:
			var mi := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(1.7, 3.4 if luz_pos.y > 2.0 else 2.2)
			mi.mesh = q
			mi.material_override = mat_haz_v
			mi.position = luz_pos
			mi.rotation.y = rot
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			_haces.append(mi)
			conteos["haces"] += 1

# ------------------------------------------- 5 · partículas GPU
func _emisor(tipo: String, zona: String, pos: Vector3, base: int,
		vida: float, caja: Vector3) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = base
	g.lifetime = vida
	g.fixed_fps = 30
	g.local_coords = false
	g.visibility_aabb = AABB(Vector3(-8, -3, -8), Vector3(16, 7, 16))
	g.position = pos
	g.set_meta("base", base)
	g.set_meta("zona", zona)
	g.set_meta("tipo", tipo)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = caja
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	var quad := QuadMesh.new()
	match tipo:
		"polvo":
			pm.direction = Vector3(0, -1, 0)
			pm.spread = 35.0
			pm.gravity = Vector3(0, -0.012, 0)
			pm.initial_velocity_min = 0.02
			pm.initial_velocity_max = 0.07
			pm.scale_min = 0.7
			pm.scale_max = 1.5
			pm.color = Color(0.85, 0.82, 0.72, 0.34)
			quad.size = Vector2(0.02, 0.02)
		"humo":
			pm.direction = Vector3(0.3, 0.25, 0)
			pm.spread = 55.0
			pm.gravity = Vector3(0, 0.008, 0)
			pm.initial_velocity_min = 0.03
			pm.initial_velocity_max = 0.09
			pm.damping_min = 0.05
			pm.damping_max = 0.12
			pm.scale_min = 0.8
			pm.scale_max = 1.9
			pm.color = Color(0.55, 0.57, 0.62, 0.10)
			mat.albedo_texture = load("res://textures/humo.png") as Texture2D
			quad.size = Vector2(0.65, 0.65)
		"chispas":
			g.explosiveness = 0.92
			g.randomness = 0.7
			pm.direction = Vector3(0, -0.4, 0)
			pm.spread = 70.0
			pm.gravity = Vector3(0, -3.2, 0)
			pm.initial_velocity_min = 0.25
			pm.initial_velocity_max = 0.85
			pm.scale_min = 0.7
			pm.scale_max = 1.3
			pm.color = Color(1.0, 0.62, 0.18, 0.95)
			quad.size = Vector2(0.016, 0.016)
	# desvanecido de entrada/salida por rampa de color
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.18, 0.75, 1.0])
	var c: Color = pm.color
	grad.colors = PackedColorArray([Color(c, 0), c, c, Color(c, 0)])
	var rampa := GradientTexture1D.new()
	rampa.gradient = grad
	pm.color_ramp = rampa
	quad.material = mat
	g.process_material = pm
	g.draw_pass_1 = quad
	add_child(g)
	_emisores.append(g)
	conteos["emisores_gpu"] += 1
	return g

func _construir_particulas_gpu() -> void:
	for v in range(N_VAGONES):
		var z0 := v * PASO
		_emisor("polvo", "vagon%d" % v, Vector3(0, 1.55, z0 + LARGO / 2),
			90, 7.0, Vector3(1.25, 1.05, 5.4))
		_emisor("humo", "vagon%d" % v, Vector3(0, 2.30, z0 + LARGO - 1.2),
			14, 9.0, Vector3(0.9, 0.25, 0.8))
		_emisor("chispas", "vagon%d" % v, Vector3(0, 2.52, z0 + LARGO / 2),
			12, 0.5, Vector3(0.05, 0.03, 0.7))
	_emisor("polvo", "estacion", Vector3(OX, 1.9, 6), 130, 8.0,
		Vector3(5.6, 1.7, 10.5))
	_emisor("humo", "estacion", Vector3(OX, 3.9, 8), 22, 11.0,
		Vector3(4.5, 0.4, 8.0))
	_emisor("chispas", "estacion", Vector3(OX, 4.05, 14), 14, 0.5,
		Vector3(0.3, 0.05, 0.3))
	_emisor("polvo", "estacion", Vector3(OX, 1.4, 32), 70, 7.0,
		Vector3(1.3, 1.0, 12.0))

# ------------------------------------- 6 · desenfoque de movimiento
func _construir_motion_blur() -> void:
	# Capa 0: sobre el 3D, DEBAJO del HUD (capa 1) — los botones y la
	# palanca nunca se desenfocan ni pierden toques (mouse_filter off).
	var capa := CanvasLayer.new()
	capa.layer = 0
	add_child(capa)
	_blur_rect = ColorRect.new()
	_blur_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blur_rect.color = Color.WHITE
	var sh := Shader.new()
	sh.code = SHADER_BLUR
	_blur_mat = ShaderMaterial.new()
	_blur_mat.shader = sh
	_blur_rect.material = _blur_mat
	_blur_rect.visible = false  # apagado = cero coste de copia de pantalla
	capa.add_child(_blur_rect)

func debug_forzar_blur(fuerza: float, dir := Vector2(1, 0.25)) -> void:
	_blur_forzado = fuerza
	_blur_dir = dir

# ------------------------------------------------- calidad y seguridad
func aplicar_calidad(nombre: String, seguridad := 0) -> void:
	_calidad = nombre
	_seguridad = seguridad
	var p := Calidad.perfil(nombre)
	# 1 · geometría extra solo desde FLUIDA y sin red de seguridad alta
	_geo_extra.visible = float(p["geo"]) >= 0.7 and seguridad < 2
	# 2 · PBR: normales fuera en BAJA o con seguridad máxima
	var pbr := float(p["pbr"])
	for m in _mats_pbr:
		(m as StandardMaterial3D).normal_enabled = pbr > 0.0 and seguridad < 3
		(m as StandardMaterial3D).normal_scale = 0.45 + 0.55 * pbr
	# 3 · niebla: más cerca en ALTA, más lejos (suave) en BAJA
	if _env:
		var niebla := float(p["niebla"])
		_env.fog_depth_begin = lerpf(8.5, 4.5, niebla)
		_env.fog_depth_end = lerpf(38.0, 23.0, niebla) + 6.0 * seguridad
		_env.fog_light_energy = lerpf(0.55, 0.95, niebla)
	# 4 · nubes: fracción visible por calidad; seguridad las recorta
	var frac_nubes := float(p["nubes"]) * (0.5 if seguridad >= 1 else 1.0)
	var visibles := int(round(_nubes.size() * frac_nubes))
	for i in range(_nubes.size()):
		(_nubes[i] as MeshInstance3D).visible = i % maxi(1,
			int(round(1.0 / maxf(frac_nubes, 0.01)))) == 0 or i < visibles / 3
	for m in _nube_mats:
		(m as ShaderMaterial).set_shader_parameter("intensidad",
			0.16 + 0.30 * float(p["nubes"]))
	# 3 · haces: intensidad por calidad, fuera con seguridad ≥ 2
	var haces := float(p["haces"]) * (0.0 if seguridad >= 2 else 1.0)
	for mi in _haces:
		(mi as MeshInstance3D).visible = haces > 0.0
	if _hace_mats.size() >= 2:
		(_hace_mats[0] as ShaderMaterial).set_shader_parameter(
			"intensidad", 0.24 * haces)
		(_hace_mats[1] as ShaderMaterial).set_shader_parameter(
			"intensidad", 0.16 * haces)
	# 5 · partículas GPU: amount por calidad, mitad con seguridad ≥ 2
	var factor := float(p["particulas"]) * (0.5 if seguridad >= 2 else 1.0)
	for g in _emisores:
		var em := g as GPUParticles3D
		em.amount = maxi(2, int(round(float(em.get_meta("base")) * factor)))
	_actualizar_emisores_cercanos()

## Red FPS: apaga efectos en escalera, jamás contenido.
## 1 = sin motion blur y nubes a la mitad · 2 = + sin haces, sin
## geometría extra y partículas a la mitad · 3 = + sin normales PBR.
func aplicar_seguridad(nivel: int) -> void:
	aplicar_calidad(_calidad, nivel)

func blur_permitido() -> bool:
	var p := Calidad.perfil(_calidad)
	return float(p["motion_blur"]) > 0.0 and _seguridad < 1

func _actualizar_emisores_cercanos() -> void:
	if juego == null or not is_instance_valid(juego):
		return
	var en_estacion: bool = juego.get("en_parte2") == true
	var vagon := 0
	if juego.has_method("vagon_de_jugador"):
		vagon = int(juego.vagon_de_jugador())
	for g in _emisores:
		var em := g as GPUParticles3D
		var zona := str(em.get_meta("zona"))
		var cerca := false
		if en_estacion:
			cerca = zona == "estacion"
		elif zona.begins_with("vagon"):
			var zv := int(zona.trim_prefix("vagon"))
			cerca = absi(zv - vagon) <= 1
			if str(em.get_meta("tipo")) == "chispas":
				cerca = zv == vagon
		em.emitting = cerca
		em.visible = cerca

func _process(delta: float) -> void:
	if juego == null or not is_instance_valid(juego):
		return
	# emisores solo cerca del jugador (revisión barata, 2 veces/s)
	_t_prox += delta
	if _t_prox >= 0.5:
		_t_prox = 0.0
		_actualizar_emisores_cercanos()
	# la niebla se oscurece en el apagón
	if _env:
		var objetivo := Color(0.03, 0.035, 0.05) \
			if juego.get("_en_apagon") == true else Color(0.15, 0.18, 0.25)
		_env.fog_light_color = _env.fog_light_color.lerp(objetivo,
			1.0 - exp(-2.5 * delta))
	# motion blur según velocidad angular de la mirada
	var jug = juego.get("jugador")
	if jug == null:
		return
	var yaw: float = jug.rotation.y
	var pitch: float = jug.get("pitch")
	var dyaw := wrapf(yaw - _yaw_prev, -PI, PI)
	var dpitch := pitch - _pitch_prev
	_yaw_prev = yaw
	_pitch_prev = pitch
	var objetivo_f := 0.0
	if _blur_forzado >= 0.0:
		objetivo_f = _blur_forzado
	elif blur_permitido() and juego.get("estado") == "juego" \
			and juego.get("en_pausa") != true and delta > 0.0:
		var vel_ang := Vector2(dyaw, dpitch).length() / delta
		var p := Calidad.perfil(_calidad)
		objetivo_f = clampf((vel_ang - 0.55) / 2.6, 0.0, 1.0) \
			* float(p["motion_blur"])
		if vel_ang > 0.05:
			_blur_dir = Vector2(-dyaw, dpitch).normalized()
	_blur_fuerza = lerpf(_blur_fuerza, objetivo_f,
		1.0 - exp(-(9.0 if objetivo_f > _blur_fuerza else 4.5) * delta))
	if _blur_fuerza < 0.01 and objetivo_f == 0.0:
		_blur_fuerza = 0.0
	_blur_rect.visible = _blur_fuerza > 0.01
	if _blur_rect.visible:
		_blur_mat.set_shader_parameter("fuerza", _blur_fuerza)
		_blur_mat.set_shader_parameter("direccion", _blur_dir)

func debug_estado() -> Dictionary:
	var nubes_vis := 0
	for mi in _nubes:
		if (mi as MeshInstance3D).visible:
			nubes_vis += 1
	var particulas := 0
	var emitiendo := 0
	for g in _emisores:
		particulas += (g as GPUParticles3D).amount
		if (g as GPUParticles3D).emitting:
			emitiendo += 1
	var pbr_on := false
	if not _mats_pbr.is_empty():
		pbr_on = (_mats_pbr[0] as StandardMaterial3D).normal_enabled
	return {
		"conteos": conteos.duplicate(),
		"pasillo_borde_min": pasillo_borde_min,
		"geo_extra_visible": _geo_extra.visible if _geo_extra else false,
		"materiales_pbr": _mats_pbr.size(),
		"pbr_normal_on": pbr_on,
		"fog_on": _env.fog_enabled if _env else false,
		"fog_fin": _env.fog_depth_end if _env else 0.0,
		"nubes_visibles": nubes_vis,
		"nubes_total": _nubes.size(),
		"particulas_amount": particulas,
		"emisores_emitiendo": emitiendo,
		"blur_permitido": blur_permitido(),
		"blur_fuerza": _blur_fuerza,
		"seguridad": _seguridad,
	}
