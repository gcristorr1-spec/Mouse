extends Node3D
## VAGÓN 0 — muestra jugable: vagón 1 (dormidos, notas, llave, maleta)
## + transición a la piscina (sombras, agua roja, garras).
## Estilo/efectos de FOBIA: geometría procedural, PBR, niebla, nubes
## tras cristales, partículas GPU, desenfoque de movimiento (FOV+viñeta).
## Calidad BAJA/FLUIDA/ALTA con autodetección y red de FPS.

const VEL := 3.0
const VEL_CORRER := 5.6

var estado := "intro"  # intro | menu | juego | nota | fin | atrapado
var sonido_on := true
var intro_t := 0.0
var intro_nodo: Node3D
var intro_cam: Camera3D
var tren_intro: Node3D
var neon_mats: Array = []
var neon_luz: OmniLight3D
var faro_intro: SpotLight3D
var lbl_titulo_intro: Label
var lbl_saltar: Label
var btn_calidad: Button
var btn_sonido: Button
var controles_hud: Array = []
var tambaleo: Array = []
var entorno: Environment  # objetos que vibran con el tren
var calidad := "FLUIDA"
var jugador: CharacterBody3D
var cabeza: Camera3D
var linterna: SpotLight3D
var luz_on := false
var pitch := 0.0
var yaw := 0.0
var joy_vec := Vector2.ZERO
var corriendo := false
var tiempo := 0.0
var fps_bajo_t := 0.0

# progreso
var notas := 0
var tiene_llave := false
var maleta_abierta := false
var puerta_abierta := false
var atrapadas := 0
var radio_dichas := {}
var puerta3: Node3D
var puerta3_col: CollisionShape3D
var puerta3_abierta := false
var puerta0: Node3D
var puerta0_col: CollisionShape3D
var clave_abierta := false
var clave_texto := ""
var clave_intentos := 0
var panel_clave: Control
var lbl_clave: Label
var panel_viejo: Control
var lbl_pregunta: Label
var btn_opciones: Array = []
var pregunta_idx := 0
var zona_actual := 0
var luz_direccional: DirectionalLight3D
var sondas_reflejo: Array = []
var refl_viewport: SubViewport
var refl_cam: Camera3D
var tecnicas_aplicadas := false
const PALABRA_CLAVE := "DESPIERTA"
const PREGUNTAS := [
	["El viejo pregunta: «¿Cómo se llama la mujer que escribió la primera nota?»", ["ELENA", "MARTA", "LUCÍA"], 0],
	["«¿A qué hora se detuvo el reloj de la cabina?»", ["00:00", "03:33", "06:06"], 1],
	["«¿Qué le pasa al agua a esa hora?»", ["Se congela", "Desaparece", "Se tiñe de rojo"], 2],
]
var objetivo := "Escucha la radio. Busca notas entre los dormidos."

# mundo
var puerta1: Node3D
var puerta_col: CollisionShape3D
var agua_mats: Array = []
var garras: Array = []       # {nodo, z, lado, fase}
var sombras_agua: Array = []
var dormidos: Array = []     # {torso, cabeza_n, fase}
var nubes: Array = []
var particulas: Array = []
var haces: Array = []
var interactivos: Array = [] # {id, pos, nodo, activo, texto}
var cerca_id := ""
var ciclo_agua := 0.0
var agua_roja := 0.0

# HUD
var hud: CanvasLayer
var lbl_objetivo: Label
var lbl_radio: Label
var lbl_prompt: Label
var lbl_info: Label
var panel_menu: Control
var panel_nota: Control
var lbl_nota: Label
var img_carta: TextureRect
var panel_objeto: Control
var img_objeto: TextureRect
var lbl_objeto: Label
var lbl_inventario: Label
var cerca_dormido := -1
var despertar_t := 0.0
var sacudida := 0.0
var objeto_bloqueado := false
var panel_fin: Control
var velo: ColorRect
var blur_rect: ColorRect
var joy_base := Vector2(150, 560)
var joy_touch := -1
var look_touch := -1
var look_last := Vector2.ZERO
var run_touch := -1
var ang_vel := 0.0
var radio_player: AudioStreamPlayer
var sfx: AudioStreamPlayer
var rng := RandomNumberGenerator.new()

const NOTAS_TEXTO := {
	"nota1": "NOTA 1 — «Me llamo ELENA. Si lees esto, no intentes despertarnos a gritos.\nEl tren escucha. Recuerda mi nombre: ELENA.»",
	"nota2": "NOTA 2 — «El reloj de la cabina se detuvo a las 03:33.\nA esa hora el agua se tiñe de rojo. Corre por el centro.»",
	"nota3": "NOTA 3 — «El viejo de la lámpara hará tres preguntas.\nLas respuestas están en estas notas. No las olvides.»",
}

func _ready() -> void:
	rng.seed = 42
	_autodetectar_calidad()
	_crear_ambiente()
	_crear_jugador()
	_crear_vagon1()
	_crear_piscina()
	_crear_vagon3()
	_crear_vagon0()
	_crear_efectos()
	_crear_hud()
	_crear_paneles_extra()
	apply_all_12_techniques(true)
	_crear_audio()
	for n in get_children():
		if "equipaje" in n.name or n.name in ["maleta_obj", "nota1_obj", "nota3_obj", "cierre"]:
			tambaleo.append({"nodo": n, "pos": n.position, "rot": n.rotation, "fase": rng.randf() * 0.6})
	_cargar_ajustes()
	_aplicar_calidad()
	_crear_intro()
	_mostrar_intro()

func _autodetectar_calidad() -> void:
	var mem: int = OS.get_memory_info().get("physical", 0)
	# Tecno Spark Go (3 GB) -> BAJA; Redmi 14C -> FLUIDA
	if mem > 0 and mem < 3500000000:
		calidad = "BAJA"
	else:
		calidad = "FLUIDA"

# ---------- materiales ----------
func _mat(tex: String, pbr: String = "", color := Color.WHITE, rough := 0.9, metal := 0.0, escala := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if tex != "" and ResourceLoader.exists("res://textures/" + tex):
		m.albedo_texture = load("res://textures/" + tex)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(escala, escala, escala)
	if pbr != "":
		if ResourceLoader.exists("res://textures/pbr/" + pbr + "_normal.png"):
			m.normal_enabled = true
			m.normal_texture = load("res://textures/pbr/" + pbr + "_normal.png")
		if ResourceLoader.exists("res://textures/pbr/" + pbr + "_rough.png"):
			m.roughness_texture = load("res://textures/pbr/" + pbr + "_rough.png")
			m.ao_enabled = true
			if ResourceLoader.exists("res://textures/pbr/" + pbr + "_ao.png"):
				m.ao_texture = load("res://textures/pbr/" + pbr + "_ao.png")
			else:
				m.ao_texture = m.roughness_texture
			m.ao_light_affect = 0.6
		m.metallic_specular = 0.65  # humedad/reflejo sutil, sin plastico
	return m

func _caja(padre: Node, pos: Vector3, tam: Vector3, mat: Material, colision := true, nombre := "caja") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.position = pos
	mi.visibility_range_end = 30.0
	mi.visibility_range_end_margin = 4.0
	if mat:
		mi.material_override = mat
	padre.add_child(mi)
	if colision:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = tam
		cs.shape = bs
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

func _cil(padre: Node, pos: Vector3, r: float, h: float, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r * 0.85
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 10
	mi.mesh = cm
	mi.position = pos
	mi.rotation = rot
	if mat:
		mi.material_override = mat
	padre.add_child(mi)
	return mi

func _esfera(padre: Node, pos: Vector3, r: float, mat: Material, escala := Vector3.ONE, seg := 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = seg
	sm.rings = maxi(6, seg * 2 / 3)
	mi.mesh = sm
	mi.position = pos
	mi.scale = escala
	mi.visibility_range_end = 17.0
	mi.visibility_range_end_margin = 2.0
	if mat:
		mi.material_override = mat
	padre.add_child(mi)
	return mi

# ---------- ambiente / jugador ----------
func _crear_ambiente() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.035, 0.045)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.36, 0.3)
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color(0.45, 0.5, 0.58)
	env.fog_density = 0.045
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_strength = 0.7
	env.glow_bloom = 0.08
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 0.82
	we.environment = env
	entorno = env
	add_child(we)
	# luces de techo tenues del vagón 1
	for z in [3.0, -1.0, -5.0, -9.0]:
		var l := OmniLight3D.new()
		l.position = Vector3(0, 2.45, z)
		l.light_color = Color(1.0, 0.72, 0.42)
		l.light_energy = 1.05
		l.omni_range = 5.5
		l.shadow_enabled = false
		add_child(l)
	# luz fría piscina
	for z in [-16.0, -23.0, -30.0]:
		var l := OmniLight3D.new()
		l.position = Vector3(0, 3.4, z)
		l.light_color = Color(0.55, 0.75, 0.85)
		l.light_energy = 1.0
		l.omni_range = 8.0
		add_child(l)

func _crear_jugador() -> void:
	jugador = CharacterBody3D.new()
	jugador.name = "Jugador"
	jugador.collision_layer = 2
	jugador.collision_mask = 1
	jugador.safe_margin = 0.001
	jugador.floor_snap_length = 0.15
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	jugador.add_child(cs)
	cabeza = Camera3D.new()
	cabeza.position = Vector3(0, 1.58, 0)
	cabeza.fov = 72.0
	cabeza.cull_mask = 3
	jugador.add_child(cabeza)
	linterna = SpotLight3D.new()
	linterna.light_color = Color(0.95, 0.97, 1.0)
	linterna.light_energy = 0.0
	linterna.spot_range = 12.0
	linterna.spot_angle = 36.0
	cabeza.add_child(linterna)
	jugador.position = Vector3(0, 0.05, 4.6)
	add_child(jugador)

# ---------- vagón 1 ----------
func _crear_vagon1() -> void:
	var m_pared := _mat("pared.png", "pared", Color(1.0, 0.98, 0.92), 0.9, 0.0, 0.5)
	var m_suelo := _mat("suelo.png", "suelo", Color(0.55, 0.42, 0.3))
	var m_techo := _mat("techo.png", "techo", Color(0.66, 0.56, 0.44))
	var m_asiento := _mat("asiento.png", "asiento", Color.WHITE, 0.95, 0.0, 1.3)
	var m_metal := _mat("puerta.png", "puerta", Color(0.62, 0.5, 0.38), 0.5, 0.65)
	# suelo/techo (z 6 .. -10)
	_caja(self, Vector3(0, -0.1, -2), Vector3(3.4, 0.2, 16.4), m_suelo)
	_caja(self, Vector3(0, 2.7, -2), Vector3(3.4, 0.2, 16.4), m_techo)
	# paredes laterales con ventanas (segmentos)
	for lado in [-1.0, 1.0]:
		_caja(self, Vector3(1.65 * lado, 0.5, -2), Vector3(0.15, 1.0, 16.4), m_pared)
		_caja(self, Vector3(1.65 * lado, 2.35, -2), Vector3(0.15, 0.7, 16.4), m_pared)
		for i in range(7):
			var z := 4.8 - i * 2.3
			_caja(self, Vector3(1.65 * lado, 1.5, z + 1.05), Vector3(0.15, 1.0, 0.35), m_pared)
			# cristal con niebla densa: nada se ve afuera
			var m_niebla := StandardMaterial3D.new()
			m_niebla.albedo_color = Color(0.42, 0.56, 0.74)
			m_niebla.emission_enabled = true
			m_niebla.emission = Color(0.3, 0.45, 0.68)
			m_niebla.emission_energy_multiplier = 0.42
			m_niebla.roughness = 0.25
			_caja(self, Vector3(1.66 * lado, 1.5, z), Vector3(0.04, 1.0, 1.75), m_niebla, false, "cristal_niebla")
			# nube volumétrica tras el cristal (capas suaves que derivan)
			for c in range(2):
				var m_nube := StandardMaterial3D.new()
				m_nube.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m_nube.albedo_color = Color(0.55, 0.7, 0.9, 0.3)
				m_nube.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				if ResourceLoader.exists("res://textures/humo.png"):
					m_nube.albedo_texture = load("res://textures/humo.png")
				var nube := _caja(self, Vector3(1.85 * lado, 1.5, z), Vector3(0.02, 1.3, 2.2), m_nube, false, "nube")
				nubes.append({"nodo": nube, "z0": z, "fase": rng.randf() * 6.28, "lado": lado})
	# pared trasera y frontal con puerta
	_caja(self, Vector3(0, 1.35, 6.1), Vector3(3.4, 2.7, 0.2), m_pared)
	_caja(self, Vector3(-1.15, 1.35, -10.1), Vector3(1.1, 2.7, 0.2), m_pared)
	_caja(self, Vector3(1.15, 1.35, -10.1), Vector3(1.1, 2.7, 0.2), m_pared)
	_caja(self, Vector3(0, 2.45, -10.1), Vector3(1.2, 0.5, 0.2), m_pared)
	# puerta corrediza
	puerta1 = Node3D.new()
	puerta1.position = Vector3(0, 0, -10.1)
	add_child(puerta1)
	_caja(puerta1, Vector3(0, 1.1, 0), Vector3(1.15, 2.2, 0.12), m_metal, false, "puerta_hoja")
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	puerta_col = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.15, 2.2, 0.2)
	puerta_col.shape = bs
	puerta_col.position = Vector3(0, 1.1, 0)
	sb.add_child(puerta_col)
	puerta1.add_child(sb)
	# letrero VAGÓN 1
	_etiqueta3d(Vector3(0, 2.32, -9.95), "VAGÓN 1", Color(0.9, 0.85, 0.7))
	# asientos + dormidos
	var ropas := [Color(0.25, 0.3, 0.45), Color(0.45, 0.25, 0.25), Color(0.3, 0.4, 0.3),
		Color(0.5, 0.42, 0.3), Color(0.35, 0.28, 0.42), Color(0.42, 0.42, 0.45)]
	var pieles := [Color(0.85, 0.65, 0.5), Color(0.65, 0.45, 0.32), Color(0.75, 0.55, 0.42)]
	var idx := 0
	for fila in range(6):
		var z := 3.2 - fila * 2.1
		for lado in [-1.0, 1.0]:
			var x: float = 1.05 * lado
			_caja(self, Vector3(x, 0.45, z), Vector3(1.05, 0.18, 0.85), m_asiento)          # base
			_caja(self, Vector3(x, 0.82, z + 0.48), Vector3(1.05, 0.78, 0.16), m_asiento)  # respaldo
			_caja(self, Vector3(x, 0.22, z), Vector3(0.9, 0.44, 0.7), m_metal)             # pie
			if idx % 6 != 5:  # casi todos ocupados
				_dormido(Vector3(x + rng.randf_range(-0.18, 0.18), 0.54, z - 0.05),
					ropas[idx % ropas.size()], pieles[idx % pieles.size()], idx)
			idx += 1
	# equipaje en rejillas
	for i in range(8):
		var lado := -1.0 if i % 2 == 0 else 1.0
		_caja(self, Vector3(1.25 * lado, 2.15, 3.5 - i * 1.7), Vector3(0.55, 0.32, 0.8),
			_mat("cuero.png", "cuero", ropas[i % ropas.size()].lightened(0.55), 0.7, 0.0, 1.5), false, "equipaje_%d" % i)
	# reloj detenido 03:33
	_etiqueta3d(Vector3(-1.55, 2.1, -6.0), "03:33", Color(0.9, 0.3, 0.3), 90.0)
	# interactivos
	_interactivo("nota1", Vector3(0.72, 0.62, 1.1), "Leer la nota")
	_interactivo("llave", Vector3(-0.72, 0.18, -3.1), "Tomar la llave")
	_interactivo("maleta", Vector3(0.78, 0.35, -5.2), "Maleta cerrada")
	_interactivo("nota3", Vector3(-0.72, 0.62, -7.3), "Leer la nota")
	_interactivo("puerta", Vector3(0, 1.1, -9.4), "Puerta al siguiente vagón")
	# objetos visibles
	var m_papel := _mat("", "", Color(0.92, 0.9, 0.82))
	_caja(self, Vector3(0.85, 0.56, 1.1), Vector3(0.3, 0.02, 0.4), m_papel, false, "nota1_obj")
	_caja(self, Vector3(-0.85, 0.56, -7.3), Vector3(0.3, 0.02, 0.4), m_papel, false, "nota3_obj")
	var m_oro := _mat("", "", Color(0.85, 0.65, 0.2), 0.35, 0.8)
	_cil(self, Vector3(-0.72, 0.16, -3.1), 0.035, 0.22, m_oro, Vector3(PI / 2, 0, 0.6))
	var maleta := _caja(self, Vector3(0.95, 0.32, -5.2), Vector3(0.55, 0.62, 0.28),
		_mat("cuero.png", "cuero", Color(1.15, 0.95, 0.8), 0.65, 0.0, 1.5), true, "maleta_obj")
	maleta.rotation.y = 0.3
	_caja(self, Vector3(0.95, 0.68, -5.2), Vector3(0.3, 0.06, 0.08), m_oro, false, "cierre")

# Rostro dormido creado en casa segun referencia de Darrin: palido, borroso
# horizontal, ojos oscuros hundidos, boca oscura distorsionada y grano.
# Glitch: cortes horizontales con desplazamiento, separacion RGB y jitter
# ocasional (rafagas cortas, no constante, para no marear ni gastar en gama baja).
var _shader_rostro: Shader = null
func _mat_rostro(idx: int, tipo := 0) -> ShaderMaterial:
	if _shader_rostro == null:
		_shader_rostro = Shader.new()
		_shader_rostro.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D rostro_tex : source_color, filter_linear_mipmap;
uniform float semilla = 0.0;
uniform float espejo = 1.0;
varying vec3 lp;
float hash1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
void vertex() { lp = VERTEX / 0.155; }
void fragment() {
	vec3 n = normalize(lp);
	vec2 uv = vec2(0.5 + n.x * 0.42 * espejo, 0.5 - n.y * 0.48);
	// rafaga glitch ocasional: ~0.35 s cada ~4 s, distinta por dormido
	float ciclo = TIME * 0.25 + semilla * 7.31;
	float rafaga = step(0.91, fract(ciclo)) * step(fract(ciclo), 0.995);
	float paso = floor(TIME * 24.0);
	// cortes horizontales: bandas de y desplazadas en x
	float banda = floor(uv.y * 22.0);
	float corte = (hash1(banda * 3.7 + paso) - 0.5) * 0.16 * rafaga;
	corte *= step(0.55, hash1(banda + paso * 0.37));
	// jitter fino ocasional de todo el rostro
	float jitter = (hash1(paso + semilla * 91.0) - 0.5) * 0.035 * rafaga;
	uv.x += corte + jitter + sin(TIME * 1.7 + semilla * 6.28) * 0.004;
	// separacion RGB durante la rafaga
	float rgb = 0.012 * rafaga + 0.0015;
	vec3 cara;
	cara.r = texture(rostro_tex, uv + vec2(rgb, 0.0)).r;
	cara.g = texture(rostro_tex, uv).g;
	cara.b = texture(rostro_tex, uv - vec2(rgb, 0.0)).b;
	// detras / laterales: pelo y sombra, sin estirar el rostro
	float frente = 1.0 - smoothstep(-0.35, 0.25, n.z);
	vec3 pelo = vec3(0.045, 0.038, 0.033);
	vec3 col = mix(pelo, cara, frente);
	ALBEDO = col * 1.3;
	ROUGHNESS = 0.88;
	SPECULAR = 0.22;
	EMISSION = cara * frente * 0.5;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _shader_rostro
	var tex := "res://textures/rostro_dormido.png"
	if tipo == 1: tex = "res://textures/rostro_grito1.png"
	elif tipo == 2: tex = "res://textures/rostro_grito2.png"
	if ResourceLoader.exists(tex):
		m.set_shader_parameter("rostro_tex", load(tex))
	m.set_shader_parameter("semilla", float(idx % 7) * 0.173 + 0.11)
	m.set_shader_parameter("espejo", -1.0 if idx % 3 == 1 else 1.0)
	return m


# Miembro articulado entre dos puntos del esqueleto (capsula orientada)
func _miembro(padre: Node, desde: Vector3, hasta: Vector3, radio: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radio
	cm.height = desde.distance_to(hasta) + radio * 1.4
	cm.radial_segments = 10
	cm.rings = 4
	mi.mesh = cm
	mi.visibility_range_end = 17.0
	mi.visibility_range_end_margin = 2.0
	mi.position = (desde + hasta) * 0.5
	var dir := (hasta - desde).normalized()
	if absf(dir.dot(Vector3.UP)) < 0.999:
		mi.transform.basis = Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.RIGHT, PI / 2)
		mi.position = (desde + hasta) * 0.5
	else:
		mi.rotation.x = 0.0 if dir.y > 0.0 else PI
	if mat:
		mi.material_override = mat
	padre.add_child(mi)
	return mi

# Mano real: palma, 4 dedos con nudillos y pulgar opuesto
func _mano(padre: Node, pos: Vector3, m_piel: Material, lado: float, giro := 0.0) -> void:
	var mano := Node3D.new()
	mano.position = pos
	mano.rotation = Vector3(1.25, giro, 0.12 * lado)
	padre.add_child(mano)
	_esfera(mano, Vector3.ZERO, 0.052, m_piel, Vector3(0.82, 1.05, 0.42), 14)  # palma
	var largos := [0.052, 0.062, 0.058, 0.046]
	for i in range(4):
		var x := -0.033 + i * 0.022
		var nudillo := Vector3(x, 0.052, 0)
		var punta := Vector3(x * 1.08, 0.052 + largos[i], -0.018)
		_miembro(mano, nudillo, punta, 0.0095, m_piel)
		_esfera(mano, nudillo, 0.011, m_piel, Vector3.ONE, 8)
	_miembro(mano, Vector3(0.045 * lado, -0.01, 0.008), Vector3(0.075 * lado, 0.038, -0.012), 0.011, m_piel)  # pulgar

func _dormido(pos: Vector3, ropa: Color, piel: Color, idx: int, tipo_rostro := 0) -> void:
	# Persona real sentada con esqueleto articulado: pelvis, columna, pecho,
	# hombros, brazos con codo/muneca/mano con dedos, piernas con rodilla/tobillo.
	var g := Node3D.new()
	g.position = pos
	add_child(g)
	var m_ropa := _mat("", "", ropa, 0.95)
	var m_pantalon := _mat("", "", ropa.darkened(0.45).lerp(Color(0.16, 0.17, 0.22), 0.5), 0.95)
	var m_camisa := _mat("", "", ropa.lightened(0.55).lerp(Color(0.85, 0.82, 0.75), 0.45), 0.9)
	var m_piel := _mat("", "", piel, 0.8)
	m_piel.rim_enabled = true
	m_piel.rim = 0.35
	m_piel.rim_tint = 0.6
	m_piel.emission_enabled = true
	m_piel.emission = Color(0.45, 0.18, 0.1)
	m_piel.emission_energy_multiplier = 0.08
	var pelos := [Color(0.1, 0.07, 0.05), Color(0.25, 0.16, 0.1), Color(0.45, 0.38, 0.3), Color(0.06, 0.06, 0.07)]
	var m_pelo := _mat("", "", pelos[idx % pelos.size()], 0.95)
	var corpulencia := 0.92 + float(idx % 4) * 0.07
	# pelvis y caderas sobre el asiento
	_esfera(g, Vector3(0, 0.07, 0.02), 0.17, m_pantalon, Vector3(1.12 * corpulencia, 0.72, 0.92), 16)
	# torso: columna + abdomen + pecho (respira), reclinado en el respaldo
	var torso := Node3D.new()
	torso.position = Vector3(0, 0.1, 0.04)
	torso.rotation.x = 0.18
	g.add_child(torso)
	_esfera(torso, Vector3(0, 0.16, 0), 0.175, m_ropa, Vector3(1.05 * corpulencia, 1.05, 0.78), 16)   # abdomen
	_esfera(torso, Vector3(0, 0.42, -0.01), 0.19, m_ropa, Vector3(1.22 * corpulencia, 1.0, 0.82), 18) # pecho/hombros
	_esfera(torso, Vector3(0, 0.4, -0.12), 0.15, m_camisa, Vector3(0.56, 1.1, 0.46), 14)              # camisa al frente
	for i in range(3):  # botones
		_esfera(torso, Vector3(0, 0.3 + i * 0.13, -0.175), 0.013, _mat("", "", Color(0.12, 0.12, 0.13), 0.5), Vector3.ONE, 8)
	_cil(torso, Vector3(0, 0.6, -0.02), 0.085, 0.07, m_camisa)  # cuello de camisa
	# cuello y cabeza caida de lado
	_cil(torso, Vector3(0, 0.63, -0.01), 0.052, 0.14, m_piel)
	var cab := Node3D.new()
	cab.position = Vector3(0.05 if idx % 2 == 0 else -0.05, 0.8, -0.03)
	cab.rotation = Vector3(0.16, 0.22 if idx % 3 == 0 else -0.14, 0.34 if idx % 2 == 0 else -0.34)
	torso.add_child(cab)
	_esfera(cab, Vector3.ZERO, 0.155, _mat_rostro(idx, tipo_rostro), Vector3(0.92, 1.08, 0.98), 24)
	_esfera(cab, Vector3(0, 0.095, 0.07), 0.16, m_pelo, Vector3(0.97, 0.7, 0.92), 16)  # pelo
	for lado in [-1.0, 1.0]:  # orejas
		_esfera(cab, Vector3(0.145 * lado, -0.01, 0.01), 0.032, m_piel, Vector3(0.45, 0.8, 0.65), 10)
	# brazos: hombro -> codo -> muneca -> mano con dedos sobre el regazo
	for lado in [-1.0, 1.0]:
		var hombro := Vector3(0.235 * corpulencia * lado, 0.52, -0.01)
		_esfera(torso, hombro, 0.088, m_ropa, Vector3.ONE, 14)
		var colgando: bool = (idx % 3 == 0 and lado > 0.0)
		var codo := Vector3(0.3 * corpulencia * lado, 0.24, -0.1 if not colgando else 0.02)
		var muneca := Vector3(0.13 * lado, 0.02, -0.34) if not colgando else Vector3(0.33 * lado, -0.04, -0.08)
		_miembro(torso, hombro, codo, 0.062, m_ropa)          # brazo (manga)
		_esfera(torso, codo, 0.055, m_ropa, Vector3.ONE, 12)  # codo
		_miembro(torso, codo, muneca, 0.047, m_ropa if idx % 2 == 0 else m_piel)  # antebrazo
		_mano(torso, muneca + Vector3(-0.02 * lado, -0.015, -0.045), m_piel, lado)
	# piernas sentadas: cadera -> rodilla -> tobillo -> zapato
	for lado in [-1.0, 1.0]:
		var cadera := Vector3(0.12 * lado, 0.03, -0.06)
		var rodilla := Vector3((0.15 + (0.03 if idx % 2 == 0 else 0.0)) * lado, -0.01, -0.46)
		var tobillo := Vector3(rodilla.x, -0.47, -0.47)
		_miembro(g, cadera, rodilla, 0.082, m_pantalon)       # muslo
		_esfera(g, rodilla, 0.07, m_pantalon, Vector3.ONE, 12) # rodilla
		_miembro(g, rodilla, tobillo, 0.058, m_pantalon)      # pantorrilla
		_esfera(g, Vector3(tobillo.x, -0.5, -0.56), 0.075, _mat("", "", Color(0.09, 0.09, 0.1), 0.55),
			Vector3(0.78, 0.5, 1.75), 12)                     # zapato
	dormidos.append({"torso": torso, "cab": cab, "fase": rng.randf() * 6.28, "pos": pos, "tipo": tipo_rostro, "idx": idx})


# Letra pintada desgastada tras el asiento (pintura pelada, aranazos, legible)
func _letra_desgastada(pos: Vector3, idx: int) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.46, 0.46)
	mi.mesh = q
	mi.position = pos
	mi.rotation.z = [0.04, -0.03, 0.02, -0.05, 0.0, 0.03, -0.02, 0.05, -0.04][idx % 9]
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 1, 1, 0.96)
	var ruta := "res://textures/letra_%d.png" % idx
	if ResourceLoader.exists(ruta):
		m.albedo_texture = load(ruta)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.88, 0.66)
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = 0.32
	m.roughness = 0.92
	mi.material_override = m
	add_child(mi)

func _etiqueta3d(pos: Vector3, texto: String, color: Color, giro_y := 0.0, tam := 0.0035) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font_size = 96
	l.pixel_size = tam
	l.modulate = color
	l.outline_size = 8
	l.position = pos
	l.rotation_degrees.y = giro_y
	add_child(l)

func _interactivo(id: String, pos: Vector3, texto: String) -> void:
	interactivos.append({"id": id, "pos": pos, "texto": texto, "activo": true})

# ---------- piscina ----------
func _crear_piscina() -> void:
	var m_pared := _mat("pared.png", "pared", Color(0.55, 0.65, 0.7))
	var m_suelo := _mat("suelo.png", "suelo", Color(0.5, 0.58, 0.62))
	var m_metal := _mat("puerta.png", "puerta", Color(0.6, 0.65, 0.7), 0.5, 0.6)
	# pasillo de transición z -10.2..-12
	_caja(self, Vector3(0, -0.1, -11.1), Vector3(2.2, 0.2, 2.0), m_suelo)
	_caja(self, Vector3(0, 2.7, -11.1), Vector3(2.2, 0.2, 2.0), m_pared)
	_caja(self, Vector3(-1.05, 1.35, -11.1), Vector3(0.15, 2.7, 2.0), m_pared)
	_caja(self, Vector3(1.05, 1.35, -11.1), Vector3(0.15, 2.7, 2.0), m_pared)
	# sala piscina z -12..-34, ancho 5.8, techo alto
	_caja(self, Vector3(0, 4.1, -23), Vector3(6.0, 0.2, 22.4), m_pared)
	_caja(self, Vector3(-2.95, 2.0, -23), Vector3(0.2, 4.2, 22.4), m_pared)
	_caja(self, Vector3(2.95, 2.0, -23), Vector3(0.2, 4.2, 22.4), m_pared)
	_caja(self, Vector3(-1.95, 2.0, -12.05), Vector3(2.0, 4.2, 0.2), m_pared)
	_caja(self, Vector3(1.95, 2.0, -12.05), Vector3(2.0, 4.2, 0.2), m_pared)
	_caja(self, Vector3(0, 3.3, -12.05), Vector3(1.9, 1.6, 0.2), m_pared)
	_caja(self, Vector3(-1.8, 2.0, -34.1), Vector3(2.4, 4.2, 0.2), m_pared)
	_caja(self, Vector3(1.8, 2.0, -34.1), Vector3(2.4, 4.2, 0.2), m_pared)
	_caja(self, Vector3(0, 3.3, -34.1), Vector3(1.2, 1.8, 0.2), m_pared)
	# pasillo central seco (el centro del piso)
	_caja(self, Vector3(0, -0.06, -23), Vector3(1.25, 0.12, 22.4), m_suelo)
	var m_linea := _mat("", "", Color(0.85, 0.7, 0.2), 0.6)
	_caja(self, Vector3(-0.58, 0.01, -23), Vector3(0.07, 0.02, 22.4), m_linea, false, "linea")
	_caja(self, Vector3(0.58, 0.01, -23), Vector3(0.07, 0.02, 22.4), m_linea, false, "linea")
	# fosas de agua a ambos lados
	for lado in [-1.0, 1.0]:
		_caja(self, Vector3(1.78 * lado, -0.55, -23), Vector3(2.3, 0.15, 22.4),
			_mat("", "", Color(0.05, 0.12, 0.16)), false, "fondo_piscina")
		_caja(self, Vector3(0.68 * lado, -0.25, -23), Vector3(0.12, 0.55, 22.4), m_metal)
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled;
uniform vec4 col_agua : source_color = vec4(0.05, 0.22, 0.3, 0.82);
uniform float rojo = 0.0;
uniform sampler2D refl_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float refl_fuerza = 0.0;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	VERTEX.y += sin(TIME * 1.6 + VERTEX.z * 1.4 + VERTEX.x * 2.0) * 0.025;
}
void fragment() {
	vec2 p = UV * vec2(14.0, 90.0);
	float n = ruido(p + TIME * 0.35) * 0.6 + ruido(p * 2.7 - TIME * 0.5) * 0.4;
	// caustics procedurales baratas
	float caust = pow(abs(sin(p.x * 2.1 + n * 6.0 + TIME) * sin(p.y * 0.55 - n * 5.0 - TIME * 0.8)), 3.0);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 c = mix(col_agua.rgb, vec3(0.45, 0.03, 0.03), rojo);
	c += caust * mix(vec3(0.10, 0.22, 0.26), vec3(0.35, 0.05, 0.04), rojo);
	// SSS aproximado (Compatibility): translucidez rojiza a contraluz
	c += vec3(0.28, 0.05, 0.04) * rojo * (0.35 + 0.65 * n);
	// reflejo planar (solo ALTA, SubViewport 256) mezclado por fresnel
	vec3 refl = texture(refl_tex, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + (n - 0.5) * 0.03).rgb;
	c = mix(c, refl, refl_fuerza * (0.25 + 0.75 * fresnel));
	ALBEDO = c;
	ALPHA = col_agua.a;
	ROUGHNESS = 0.12 + n * 0.15;
	METALLIC = 0.1;
	SPECULAR = 0.75;
	NORMAL_MAP = vec3(0.5 + (n - 0.5) * 0.35, 0.5 + (ruido(p * 1.7 + 4.0) - 0.5) * 0.35, 1.0);
	EMISSION = c * (0.06 + rojo * 0.10);
}
"""
		var sm := ShaderMaterial.new()
		sm.shader = sh
		agua_mats.append(sm)
		var agua := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(2.25, 22.4)
		pm.subdivide_width = 6
		pm.subdivide_depth = 60
		agua.mesh = pm
		agua.position = Vector3(1.78 * lado, -0.12, -23)
		agua.material_override = sm
		agua.layers = 2
		add_child(agua)
		# sombras que nadan bajo el agua
		for i in range(4):
			var m_sombra := StandardMaterial3D.new()
			m_sombra.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m_sombra.albedo_color = Color(0.01, 0.02, 0.03, 0.75)
			m_sombra.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			var s := _esfera(self, Vector3(1.78 * lado, -0.2, -15 - i * 5), 0.5, m_sombra, Vector3(0.8, 0.25, 2.2))
			sombras_agua.append({"nodo": s, "lado": lado, "fase": rng.randf() * 6.28, "vel": rng.randf_range(0.5, 0.9)})
	# garras que salen del agua
	var m_garra := StandardMaterial3D.new()
	m_garra.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_garra.albedo_color = Color(0.1, 0.1, 0.13, 0.82)
	m_garra.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if ResourceLoader.exists("res://textures/humo.png"):
		m_garra.albedo_texture = load("res://textures/humo.png")
	var posiciones := [[-16.5, -1.0], [-20.5, 1.0], [-24.5, -1.0], [-28.5, 1.0], [-31.5, -1.0]]
	for p in posiciones:
		var g := Node3D.new()
		g.position = Vector3(0.95 * p[1], -1.15, p[0])
		add_child(g)
		_cil(g, Vector3(0, 0.55, 0), 0.16, 1.1, m_garra, Vector3(0, 0, 0.35 * p[1]))
		for d in range(4):
			var dedo := _cil(g, Vector3(-0.28 * p[1] + (d - 1.5) * 0.07, 1.25, (d - 1.5) * 0.16),
				0.045, 0.85, m_garra, Vector3((d - 1.5) * 0.35, 0, 0.85 * p[1]))
			dedo.scale = Vector3(1, 1, 1)
		# cuerpo de pura neblina/humo + dos ojos brillantes rojos
		for b in range(5):
			_esfera(g, Vector3(rng.randf_range(-0.25, 0.25), 0.75 + b * 0.22, rng.randf_range(-0.3, 0.3)),
				rng.randf_range(0.3, 0.5), m_garra, Vector3(1.1, 0.8, 1.1))
		var m_ojo := StandardMaterial3D.new()
		m_ojo.albedo_color = Color(1, 0.05, 0.05)
		m_ojo.emission_enabled = true
		m_ojo.emission = Color(1, 0.02, 0.02)
		m_ojo.emission_energy_multiplier = 3.5
		m_ojo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var ojos: Array = []
		for eo in [-1.0, 1.0]:
			ojos.append(_esfera(g, Vector3(-0.34 * p[1], 1.62, 0.14 * eo), 0.045, m_ojo))
		# partículas de humo del cuerpo
		var humo := GPUParticles3D.new()
		humo.amount = 90
		humo.lifetime = 2.2
		humo.position = Vector3(0, 1.0, 0)
		var hpm := ParticleProcessMaterial.new()
		hpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		hpm.emission_sphere_radius = 0.45
		hpm.direction = Vector3(0, 1, 0)
		hpm.spread = 40.0
		hpm.initial_velocity_min = 0.15
		hpm.initial_velocity_max = 0.45
		hpm.gravity = Vector3(0, 0.25, 0)
		hpm.scale_min = 1.5
		hpm.scale_max = 3.0
		hpm.color = Color(0.55, 0.6, 0.68, 0.35)
		humo.process_material = hpm
		var hq := QuadMesh.new()
		hq.size = Vector2(0.35, 0.35)
		var hm := StandardMaterial3D.new()
		hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hm.albedo_color = Color(0.55, 0.6, 0.68, 0.35)
		hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		if ResourceLoader.exists("res://textures/humo.png"):
			hm.albedo_texture = load("res://textures/humo.png")
		hq.material = hm
		humo.draw_pass_1 = hq
		g.add_child(humo)
		particulas.append(humo)
		garras.append({"nodo": g, "z": p[0], "lado": p[1], "fase": rng.randf() * 6.28, "activa": 0.0, "ojos": ojos})
	# puerta al vagón 3 (corrediza)
	puerta3 = Node3D.new()
	puerta3.position = Vector3(0, 0, -34.0)
	add_child(puerta3)
	_caja(puerta3, Vector3(0, 1.15, 0), Vector3(1.2, 2.3, 0.14), m_metal, false, "puerta3_hoja")
	var sb3 := StaticBody3D.new()
	sb3.collision_layer = 1
	puerta3_col = CollisionShape3D.new()
	var bs3 := BoxShape3D.new()
	bs3.size = Vector3(1.2, 2.3, 0.2)
	puerta3_col.shape = bs3
	puerta3_col.position = Vector3(0, 1.15, 0)
	sb3.add_child(puerta3_col)
	puerta3.add_child(sb3)
	_etiqueta3d(Vector3(0, 2.65, -33.8), "VAGÓN 3", Color(0.9, 0.85, 0.7))
	_etiqueta3d(Vector3(0, 3.0, -12.4), "CORRE POR EL CENTRO", Color(0.9, 0.35, 0.3))
	_interactivo("salida", Vector3(0, 1.1, -33.2), "Puerta del vagón 3")

# ---------- efectos FOBIA ----------
func _crear_efectos() -> void:
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 7
	# geometría procedural: escombros, tablones, óxido, telarañas
	var m_oxido := _mat("oxido.png", "", Color(0.6, 0.45, 0.35))
	var m_madera := _mat("", "", Color(0.4, 0.28, 0.16), 0.95)
	for i in range(46):
		var en_piscina := i > 30
		var z := rng2.randf_range(-32, -13) if en_piscina else rng2.randf_range(-9.5, 5.5)
		var x := rng2.randf_range(-0.45, 0.45) if en_piscina else (0.55 if i % 2 == 0 else -0.55)
		var e := _caja(self, Vector3(x, 0.03, z), Vector3(rng2.randf_range(0.08, 0.3), 0.05, rng2.randf_range(0.08, 0.3)),
			m_oxido if i % 3 == 0 else m_madera, false, "escombro")
		e.rotation.y = rng2.randf() * 3.14
	for i in range(14):
		var lado := -1.0 if i % 2 == 0 else 1.0
		var m_tela := StandardMaterial3D.new()
		m_tela.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m_tela.albedo_color = Color(1, 1, 1, 0.5)
		m_tela.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if ResourceLoader.exists("res://textures/telarana.png"):
			m_tela.albedo_texture = load("res://textures/telarana.png")
		var t := _caja(self, Vector3(1.5 * lado, 2.35, 4.5 - i * 1.05), Vector3(0.02, 0.7, 0.7), m_tela, false, "telarana")
		t.rotation.x = 0.4
	# haces de luz (dispersión atmosférica barata)
	for i in range(8):
		var m_haz := StandardMaterial3D.new()
		m_haz.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m_haz.albedo_color = Color(0.75, 0.82, 0.92, 0.028)
		m_haz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m_haz.cull_mode = BaseMaterial3D.CULL_DISABLED
		var lado := -1.0 if i % 2 == 0 else 1.0
		var haz := _caja(self, Vector3(0.8 * lado, 1.5, 4.0 - i * 1.9), Vector3(1.3, 0.85, 0.4), m_haz, false, "haz")
		haz.rotation.z = 0.5 * lado
		haces.append(haz)
	# desgaste visible: asientos rotos, óxido, pintura pelada, humedad, arañazos
	var m_roto := _mat("", "", Color(0.04, 0.05, 0.04), 1.0)
	var m_espuma := _mat("", "", Color(0.72, 0.64, 0.42), 1.0)
	var m_pelada := _mat("", "", Color(0.5, 0.42, 0.33), 0.95)
	var m_humedo := _mat("", "", Color(0.05, 0.07, 0.08), 0.18, 0.25)
	var m_arania := _mat("", "", Color(0.8, 0.78, 0.72), 0.6, 0.4)
	for i in range(10):  # rotos en respaldos/bases de asientos
		var lado := -1.0 if i % 2 == 0 else 1.0
		var z := 3.0 - i * 1.25
		var roto := _caja(self, Vector3(1.05 * lado + rng2.randf_range(-0.25, 0.25), 0.95, z + 0.4),
			Vector3(rng2.randf_range(0.18, 0.4), rng2.randf_range(0.1, 0.26), 0.03), m_roto, false, "asiento_roto")
		roto.rotation.z = rng2.randf_range(-0.5, 0.5)
		_caja(self, roto.position + Vector3(0.05, -0.04, -0.012), Vector3(0.14, 0.08, 0.032), m_espuma, false, "espuma")
	for i in range(16):  # óxido que chorrea + pintura pelada en paredes
		var lado := -1.0 if i % 2 == 0 else 1.0
		var z := rng2.randf_range(-9.5, 5.5)
		_caja(self, Vector3(1.56 * lado, rng2.randf_range(0.5, 1.1), z),
			Vector3(0.03, rng2.randf_range(0.5, 1.1), rng2.randf_range(0.1, 0.3)), m_oxido, false, "oxido_pared")
		var pel := _caja(self, Vector3(1.56 * lado, rng2.randf_range(1.2, 2.3), z + 0.6),
			Vector3(0.03, rng2.randf_range(0.1, 0.3), rng2.randf_range(0.12, 0.35)), m_pelada, false, "pintura_pelada")
		pel.rotation.x = rng2.randf_range(-0.3, 0.3)
	for i in range(9):  # humedad brillante en suelo y bajo ventanas
		_caja(self, Vector3(rng2.randf_range(-0.9, 0.9), 0.012, rng2.randf_range(-9.5, 5.5)),
			Vector3(rng2.randf_range(0.4, 0.9), 0.015, rng2.randf_range(0.5, 1.4)), m_humedo, false, "humedad")
	for i in range(22):  # arañazos finos en paredes/puerta
		var lado := -1.0 if i % 2 == 0 else 1.0
		var ar := _caja(self, Vector3(1.55 * lado, rng2.randf_range(0.7, 2.2), rng2.randf_range(-9.5, 5.5)),
			Vector3(0.02, 0.014, rng2.randf_range(0.18, 0.45)), m_arania, false, "aranazo")
		ar.rotation.x = rng2.randf_range(-0.35, 0.35)
	# partículas GPU: polvo en vagón, vapor sobre piscina
	_particulas(Vector3(0, 1.6, -2), Vector3(1.4, 1.0, 7.5), 260, Color(0.8, 0.82, 0.85, 0.35), 0.02, -0.03)
	_particulas(Vector3(0, 0.5, -23), Vector3(2.4, 0.5, 10.5), 320, Color(0.7, 0.85, 0.9, 0.3), 0.05, 0.12)

func _particulas(pos: Vector3, caja_ext: Vector3, cantidad: int, color: Color, tam: float, subida: float) -> void:
	var p := GPUParticles3D.new()
	p.amount = cantidad
	p.lifetime = 5.0
	p.position = pos
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = caja_ext
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 25.0
	pm.initial_velocity_min = absf(subida) * 0.5
	pm.initial_velocity_max = absf(subida)
	pm.gravity = Vector3(0, subida, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	pm.color = color
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(tam, tam)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	if ResourceLoader.exists("res://textures/humo.png"):
		m.albedo_texture = load("res://textures/humo.png")
	quad.material = m
	p.draw_pass_1 = quad
	add_child(p)
	particulas.append(p)

func _aplicar_calidad() -> void:
	var mult := 0.35 if calidad == "BAJA" else (0.7 if calidad == "FLUIDA" else 1.0)
	for p in particulas:
		p.amount_ratio = mult
	for i in range(nubes.size()):
		nubes[i]["nodo"].visible = calidad != "BAJA" or i % 2 == 0
	for i in range(haces.size()):
		haces[i].visible = calidad != "BAJA"
	if entorno:
		entorno.glow_enabled = calidad != "BAJA"
	if luz_direccional:
		luz_direccional.shadow_enabled = calidad == "ALTA"
		luz_direccional.visible = calidad != "BAJA"
	for sonda in sondas_reflejo:
		sonda.visible = calidad != "BAJA"
	if refl_viewport:
		refl_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if calidad == "ALTA" else SubViewport.UPDATE_DISABLED
	for m in agua_mats:
		m.set_shader_parameter("refl_fuerza", 0.55 if calidad == "ALTA" else 0.0)
	if blur_rect:
		blur_rect.visible = calidad != "BAJA"
	if lbl_info:
		lbl_info.text = "Calidad: " + calidad + " · objetivo 60 fps"
	if btn_calidad:
		btn_calidad.text = "CALIDAD: " + calidad

# ---------- HUD ----------
func _lbl(texto: String, pos: Vector2, tam: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = texto
	l.position = pos
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	hud.add_child(l)
	return l

func _crear_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	# vineta de sueno: bordes desenfocados + oscuros, centro nitido (gama baja: 8 muestras)
	blur_rect = ColorRect.new()
	blur_rect.color = Color(1, 1, 1, 1)
	blur_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh_vineta := Shader.new()
	sh_vineta.code = """
shader_type canvas_item;
uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;
uniform float fuerza = 1.0;
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - vec2(0.5, 0.5);
	c.x *= 0.72;
	float dist = length(c) * 2.0;
	float pulso = sin(TIME * 0.55) * 0.018;
	float borde = smoothstep(0.52 + pulso, 1.08, dist);
	float radio = borde * 0.011 * fuerza;
	vec3 col = texture(pantalla, uv).rgb;
	vec3 borroso = col;
	borroso += texture(pantalla, uv + vec2(radio, 0.0)).rgb;
	borroso += texture(pantalla, uv - vec2(radio, 0.0)).rgb;
	borroso += texture(pantalla, uv + vec2(0.0, radio)).rgb;
	borroso += texture(pantalla, uv - vec2(0.0, radio)).rgb;
	borroso += texture(pantalla, uv + vec2(radio, radio) * 0.7).rgb;
	borroso += texture(pantalla, uv - vec2(radio, radio) * 0.7).rgb;
	borroso += texture(pantalla, uv + vec2(radio, -radio) * 0.7).rgb;
	borroso += texture(pantalla, uv - vec2(radio, -radio) * 0.7).rgb;
	borroso /= 9.0;
	vec3 salida = mix(col, borroso, borde);
	float gris = dot(salida, vec3(0.333));
	salida = mix(salida, vec3(gris) * vec3(0.92, 0.95, 1.05), borde * 0.35);
	salida *= 1.0 - borde * 0.52;
	COLOR = vec4(salida, 1.0);
}
"""
	var mat_vineta := ShaderMaterial.new()
	mat_vineta.shader = sh_vineta
	blur_rect.material = mat_vineta
	hud.add_child(blur_rect)
	var vineta_rect := TextureRect.new()
	vineta_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vineta_rect.stretch_mode = TextureRect.STRETCH_SCALE
	vineta_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	vineta_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://textures/vineta_sueno.png"):
		vineta_rect.texture = load("res://textures/vineta_sueno.png")
	hud.add_child(vineta_rect)
	lbl_objetivo = _lbl("", Vector2(24, 16), 26, Color(0.95, 0.9, 0.75))
	lbl_info = _lbl("", Vector2(24, 52), 20, Color(0.75, 0.8, 0.85))
	lbl_radio = _lbl("", Vector2(300, 612), 23, Color(0.65, 0.95, 0.75))
	lbl_prompt = _lbl("", Vector2(440, 520), 30, Color(1, 0.95, 0.8))
	# controles táctiles (zonas; dibujo simple)
	controles_hud.append(_lbl("◯", joy_base - Vector2(38, 62), 92, Color(1, 1, 1, 0.35)))
	controles_hud.append(_lbl("ACCIÓN", Vector2(1120, 520), 30, Color(1, 1, 1, 0.75)))
	controles_hud.append(_lbl("CORRER", Vector2(1010, 610), 26, Color(1, 1, 1, 0.65)))
	controles_hud.append(_lbl("LUZ", Vector2(1180, 610), 26, Color(1, 1, 1, 0.65)))
	controles_hud.append(lbl_info)
	controles_hud.append(lbl_objetivo)
	controles_hud.append(lbl_radio)
	controles_hud.append(lbl_prompt)
	velo = ColorRect.new()
	velo.color = Color(0, 0, 0, 0)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(velo)
	# menú principal tras la intro: fondo tren/niebla + botones táctiles
	panel_menu = Control.new()
	panel_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(panel_menu)
	if ResourceLoader.exists("res://textures/logo_vagon0.jpg"):
		var fondo_img := TextureRect.new()
		fondo_img.texture = load("res://textures/logo_vagon0.jpg")
		fondo_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fondo_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		fondo_img.set_anchors_preset(Control.PRESET_FULL_RECT)
		fondo_img.modulate = Color(0.82, 0.82, 0.85)
		panel_menu.add_child(fondo_img)
	var fondo := ColorRect.new()
	fondo.color = Color(0.01, 0.01, 0.014, 0.38)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_menu.add_child(fondo)
	var t := Label.new()
	t.text = "VAGÓN 0"
	t.position = Vector2(70, 48)
	t.add_theme_font_size_override("font_size", 118)
	t.add_theme_color_override("font_color", Color(1.0, 0.92, 0.92))
	t.add_theme_color_override("font_shadow_color", Color(0.85, 0.05, 0.12, 0.95))
	t.add_theme_constant_override("shadow_offset_x", 0)
	t.add_theme_constant_override("shadow_offset_y", 0)
	panel_menu.add_child(t)
	var s := Label.new()
	s.text = "nadie despierta… menos tú"
	s.position = Vector2(78, 182)
	s.add_theme_font_size_override("font_size", 34)
	s.add_theme_color_override("font_color", Color(0.85, 0.3, 0.32))
	panel_menu.add_child(s)
	var botones := [
		["JUGAR", func() -> void: _empezar()],
		["CALIDAD: FLUIDA", func() -> void: _ciclar_calidad()],
		["SONIDO: SÍ", func() -> void: _alternar_sonido()],
		["SALIR", func() -> void: get_tree().quit()],
	]
	for i in range(botones.size()):
		var b := Button.new()
		b.name = "Btn" + str(botones[i][0]).split(":")[0].capitalize()
		b.text = botones[i][0]
		b.position = Vector2(70, 252 + i * 104)
		b.size = Vector2(400, 84)
		b.add_theme_font_size_override("font_size", 40)
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = Color(0.02, 0.05, 0.07, 0.82)
		estilo.border_color = Color(0.9, 0.12, 0.2, 0.95)
		estilo.set_border_width_all(2)
		estilo.set_corner_radius_all(14)
		b.add_theme_stylebox_override("normal", estilo)
		var estilo_p := estilo.duplicate() as StyleBoxFlat
		estilo_p.bg_color = Color(0.42, 0.05, 0.09, 0.95)
		b.add_theme_stylebox_override("pressed", estilo_p)
		b.add_theme_stylebox_override("hover", estilo_p)
		b.add_theme_color_override("font_color", Color(0.9, 0.97, 1.0))
		b.pressed.connect(botones[i][1])
		panel_menu.add_child(b)
		if i == 1:
			btn_calidad = b
		if i == 2:
			btn_sonido = b
	# título de la intro (sobre la oscuridad, tras desaparecer tren y 0)
	var logo_intro := TextureRect.new()
	logo_intro.name = "LogoIntro"
	if ResourceLoader.exists("res://textures/logo_vagon0.jpg"):
		logo_intro.texture = load("res://textures/logo_vagon0.jpg")
	logo_intro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_intro.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	logo_intro.position = Vector2(380, 70)
	logo_intro.size = Vector2(520, 520)
	logo_intro.modulate.a = 0.0
	logo_intro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(logo_intro)
	lbl_titulo_intro = Label.new()
	lbl_titulo_intro.text = "VAGÓN 0"
	lbl_titulo_intro.position = Vector2(415, 585)
	lbl_titulo_intro.add_theme_font_size_override("font_size", 84)
	lbl_titulo_intro.add_theme_color_override("font_color", Color(1.0, 0.92, 0.92))
	lbl_titulo_intro.modulate.a = 0.0
	hud.add_child(lbl_titulo_intro)
	lbl_saltar = Label.new()
	lbl_saltar.text = "toca para saltar"
	lbl_saltar.position = Vector2(545, 650)
	lbl_saltar.add_theme_font_size_override("font_size", 26)
	lbl_saltar.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
	hud.add_child(lbl_saltar)
	# panel nota
	panel_nota = Control.new()
	panel_nota.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_nota.visible = false
	hud.add_child(panel_nota)
	var nf := ColorRect.new()
	nf.color = Color(0.02, 0.02, 0.025, 0.82)
	nf.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_nota.add_child(nf)
	# la carta misma: papel viejo en pantalla, sin caja de texto
	img_carta = TextureRect.new()
	img_carta.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img_carta.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img_carta.set_anchors_preset(Control.PRESET_FULL_RECT)
	img_carta.offset_left = 90
	img_carta.offset_right = -90
	img_carta.offset_top = 30
	img_carta.offset_bottom = -70
	img_carta.rotation = -0.018
	img_carta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_nota.add_child(img_carta)
	lbl_nota = Label.new()
	lbl_nota.visible = false
	panel_nota.add_child(lbl_nota)
	var cerrar := Label.new()
	cerrar.text = "Toca para guardar la nota"
	cerrar.position = Vector2(430, 660)
	cerrar.add_theme_font_size_override("font_size", 28)
	cerrar.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	panel_nota.add_child(cerrar)
	# objeto grande en pantalla (llave / maletin / rostro al despertar)
	panel_objeto = Control.new()
	panel_objeto.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_objeto.visible = false
	hud.add_child(panel_objeto)
	var of := ColorRect.new()
	of.color = Color(0.01, 0.01, 0.015, 0.78)
	of.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_objeto.add_child(of)
	img_objeto = TextureRect.new()
	img_objeto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img_objeto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img_objeto.set_anchors_preset(Control.PRESET_FULL_RECT)
	img_objeto.offset_left = 40
	img_objeto.offset_right = -40
	img_objeto.offset_top = 40
	img_objeto.offset_bottom = -120
	img_objeto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_objeto.add_child(img_objeto)
	lbl_objeto = Label.new()
	lbl_objeto.position = Vector2(140, 610)
	lbl_objeto.size = Vector2(1000, 60)
	lbl_objeto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_objeto.add_theme_font_size_override("font_size", 40)
	lbl_objeto.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))
	panel_objeto.add_child(lbl_objeto)
	lbl_inventario = _lbl("", Vector2(1150, 16), 44, Color(1.0, 0.85, 0.45))
	# fin muestra
	panel_fin = Control.new()
	panel_fin.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_fin.visible = false
	hud.add_child(panel_fin)
	var ff := ColorRect.new()
	ff.color = Color(0.01, 0.012, 0.018, 0.95)
	ff.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_fin.add_child(ff)
	var ft := Label.new()
	ft.text = "MUESTRA COMPLETA\n\nCruzaste la piscina.\nEl vagón 3, el vagón 0 y el viejo\nde la lámpara esperan tu veredicto."
	ft.position = Vector2(340, 200)
	ft.add_theme_font_size_override("font_size", 44)
	ft.add_theme_color_override("font_color", Color(0.9, 0.9, 0.92))
	panel_fin.add_child(ft)


# ---------- ajustes ----------
func _cargar_ajustes() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://ajustes.cfg") == OK:
		calidad = str(cfg.get_value("juego", "calidad", calidad))
		sonido_on = bool(cfg.get_value("juego", "sonido", true))
	_aplicar_sonido()

func _guardar_ajustes() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("juego", "calidad", calidad)
	cfg.set_value("juego", "sonido", sonido_on)
	cfg.save("user://ajustes.cfg")

func _aplicar_sonido() -> void:
	AudioServer.set_bus_mute(0, not sonido_on)
	if btn_sonido:
		btn_sonido.text = "SONIDO: SÍ" if sonido_on else "SONIDO: NO"

func _ciclar_calidad() -> void:
	calidad = "FLUIDA" if calidad == "BAJA" else ("ALTA" if calidad == "FLUIDA" else "BAJA")
	_aplicar_calidad()
	_guardar_ajustes()
	_sfx("clic")

func _alternar_sonido() -> void:
	sonido_on = not sonido_on
	_aplicar_sonido()
	_guardar_ajustes()
	if sonido_on:
		_sfx("clic")

# ---------- intro: 0 de neón, tren saliendo, desaparecen ----------
func _mat_neon(color: Color, energia: float, alfa := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if alfa < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	m.albedo_color = Color(color.r, color.g, color.b, alfa)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energia
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	neon_mats.append({"mat": m, "color": color, "energia": energia, "alfa": alfa})
	return m

func _crear_intro() -> void:
	intro_nodo = Node3D.new()
	intro_nodo.position = Vector3(100, 0, 0)  # lejos del vagón, oscuridad total
	add_child(intro_nodo)
	intro_cam = Camera3D.new()
	intro_cam.position = Vector3(0, 1.7, 13.5)
	intro_cam.fov = 62.0
	intro_nodo.add_child(intro_cam)
	# suelo oscuro + vías que salen del 0 hacia la cámara
	var m_suelo := _mat("", "", Color(0.015, 0.017, 0.022), 0.95)
	m_suelo.disable_fog = true
	_caja(intro_nodo, Vector3(0, -0.12, -4), Vector3(16, 0.2, 42), m_suelo, false, "suelo_intro")
	var m_riel := _mat("", "", Color(0.35, 0.4, 0.48), 0.3, 0.9)
	m_riel.disable_fog = true
	for lado in [-0.72, 0.72]:
		_caja(intro_nodo, Vector3(lado, 0.03, -4), Vector3(0.09, 0.07, 40), m_riel, false, "riel")
	for i in range(26):
		_caja(intro_nodo, Vector3(0, 0.0, 11.0 - i * 1.15), Vector3(2.1, 0.06, 0.32),
			_mat("", "", Color(0.05, 0.04, 0.03), 0.95), false, "durmiente")
	# el 0 de neón: anillo principal + halos (glow barato gama baja)
	var m_neon := _mat_neon(Color(1.0, 0.08, 0.16), 3.4)
	var m_halo := _mat_neon(Color(1.0, 0.1, 0.2), 1.5, 0.18)
	var m_halo2 := _mat_neon(Color(0.85, 0.05, 0.12), 1.1, 0.12)
	for datos in [[1.55, 1.78, m_neon], [1.42, 1.95, m_halo], [1.3, 2.2, m_halo2]]:
		var toro := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = datos[0]
		tm.outer_radius = datos[1]
		tm.rings = 48
		tm.ring_segments = 12
		toro.mesh = tm
		toro.position = Vector3(0, 2.05, 0)
		toro.rotation_degrees.x = 90.0  # anillo de pie, frente a la cámara
		toro.scale = Vector3(0.82, 1.0, 1.18)  # forma de 0, no círculo
		toro.material_override = datos[2]
		intro_nodo.add_child(toro)
	var luz_frente := OmniLight3D.new()
	luz_frente.position = Vector3(0, 2.4, 11.5)
	luz_frente.light_color = Color(1.0, 0.8, 0.6)
	luz_frente.light_energy = 0.85
	luz_frente.omni_range = 22.0
	intro_nodo.add_child(luz_frente)
	neon_luz = OmniLight3D.new()
	neon_luz.position = Vector3(0, 2.05, 1.2)
	neon_luz.light_color = Color(1.0, 0.12, 0.2)
	neon_luz.light_energy = 0.0
	neon_luz.omni_range = 11.0
	intro_nodo.add_child(neon_luz)
	# niebla/humo alrededor del 0
	var humo := GPUParticles3D.new()
	humo.amount = 160
	humo.lifetime = 4.0
	humo.position = Vector3(0, 1.6, -0.6)
	var hpm := ParticleProcessMaterial.new()
	hpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	hpm.emission_sphere_radius = 2.3
	hpm.direction = Vector3(0, 1, 0)
	hpm.spread = 55.0
	hpm.initial_velocity_min = 0.12
	hpm.initial_velocity_max = 0.4
	hpm.gravity = Vector3(0, 0.06, 0)
	hpm.scale_min = 2.0
	hpm.scale_max = 4.5
	hpm.color = Color(0.6, 0.35, 0.38, 0.30)
	humo.process_material = hpm
	var hq := QuadMesh.new()
	hq.size = Vector2(0.55, 0.55)
	var hm := StandardMaterial3D.new()
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.albedo_color = Color(0.6, 0.35, 0.38, 0.30)
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.disable_fog = true
	if ResourceLoader.exists("res://textures/humo.png"):
		hm.albedo_texture = load("res://textures/humo.png")
	hq.material = hm
	humo.draw_pass_1 = hq
	intro_nodo.add_child(humo)
	particulas.append(humo)
	# tren que sale del 0 hacia la cámara
	tren_intro = Node3D.new()
	intro_nodo.add_child(tren_intro)
	var m_cuerpo := _mat("pared.png", "pared", Color(0.55, 0.48, 0.42), 0.45, 0.65)
	m_cuerpo.disable_fog = true
	var m_oscuro := _mat("", "", Color(0.05, 0.055, 0.07), 0.6, 0.4)
	m_oscuro.disable_fog = true
	var m_ventana := StandardMaterial3D.new()
	m_ventana.albedo_color = Color(1.0, 0.82, 0.5)
	m_ventana.emission_enabled = true
	m_ventana.emission = Color(1.0, 0.72, 0.35)
	m_ventana.emission_energy_multiplier = 1.05
	m_ventana.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_ventana.disable_fog = true
	for v in range(4):  # locomotora + 3 vagones
		var zc := -v * 7.4
		_caja(tren_intro, Vector3(0, 1.75, zc), Vector3(2.75, 2.9, 6.9), m_cuerpo, false, "vagon_intro")
		_caja(tren_intro, Vector3(0, 3.32, zc), Vector3(2.45, 0.28, 6.5), m_oscuro, false, "techo_intro")
		_caja(tren_intro, Vector3(0, 0.28, zc), Vector3(2.3, 0.55, 6.4), m_oscuro, false, "bajo_intro")
		for lado in [-1.0, 1.0]:
			for w in range(5):
				_caja(tren_intro, Vector3(1.39 * lado, 2.25, zc + 2.4 - w * 1.2),
					Vector3(0.04, 0.78, 0.82), m_ventana, false, "ventana_intro")
	# frente: parabrisas, faro y franja roja
	_caja(tren_intro, Vector3(-0.58, 2.5, 3.47), Vector3(0.95, 0.95, 0.06), m_ventana, false, "parabrisas")
	_caja(tren_intro, Vector3(0.58, 2.5, 3.47), Vector3(0.95, 0.95, 0.06), m_ventana, false, "parabrisas")
	_caja(tren_intro, Vector3(0, 2.5, 3.48), Vector3(0.14, 0.95, 0.06), m_oscuro, false, "marco")
	_caja(tren_intro, Vector3(0, 1.15, 3.47), Vector3(2.75, 0.3, 0.06),
		_mat_neon(Color(0.9, 0.12, 0.2), 1.6), false, "franja")
	var m_faro := _mat_neon(Color(1.0, 0.95, 0.8), 5.0)
	_esfera(tren_intro, Vector3(0, 1.75, 3.52), 0.21, m_faro)
	for lado in [-0.95, 0.95]:
		_esfera(tren_intro, Vector3(lado, 0.95, 3.5), 0.11, m_faro)
	faro_intro = SpotLight3D.new()
	faro_intro.position = Vector3(0, 1.75, 3.6)
	faro_intro.light_color = Color(1.0, 0.93, 0.75)
	faro_intro.light_energy = 3.2
	faro_intro.spot_range = 26.0
	faro_intro.spot_angle = 24.0
	faro_intro.rotation_degrees = Vector3(0, 180, 0)  # hacia la cámara (+Z local del tren)
	tren_intro.add_child(faro_intro)
	_aplicar_intro(0.0)

func _mostrar_intro() -> void:
	estado = "intro"
	intro_t = 0.0
	intro_nodo.visible = true
	intro_cam.current = true
	panel_menu.visible = false
	for c in controles_hud:
		c.visible = false
	entorno.background_color = Color(0.002, 0.002, 0.004)
	entorno.fog_enabled = false
	entorno.ambient_light_energy = 0.12
	lbl_titulo_intro.visible = true
	lbl_saltar.visible = true
	var li3 := hud.get_node_or_null("LogoIntro") as TextureRect
	if li3:
		li3.visible = true
		li3.modulate.a = 0.0
	_aplicar_intro(0.0)
	_sfx("frenazo")

func _terminar_intro() -> void:
	entorno.background_color = Color(0.03, 0.035, 0.045)
	entorno.fog_enabled = true
	entorno.ambient_light_energy = 0.55
	intro_nodo.visible = false
	lbl_titulo_intro.visible = false
	lbl_saltar.visible = false
	var li2 := hud.get_node_or_null("LogoIntro") as TextureRect
	if li2:
		li2.visible = false
	cabeza.current = true
	_mostrar_menu()

## Línea de tiempo determinista (6,5 s): neón parpadea y enciende,
## el tren sale del 0 hacia la cámara, ambos desaparecen, título.
func _aplicar_intro(t: float) -> void:
	# neón: parpadeo 0-1,2 s, firme, muere 4,6-5,4 s
	var encendido := 0.0
	if t < 1.2:
		encendido = 1.0 if fmod(t * 9.0, 1.0) > 0.45 else 0.08
	elif t < 4.6:
		encendido = 1.0
	elif t < 5.4:
		encendido = 1.0 - (t - 4.6) / 0.8
		if fmod(t * 14.0, 1.0) > 0.6:
			encendido *= 0.25
	for d in neon_mats:
		var m: StandardMaterial3D = d["mat"]
		m.emission_energy_multiplier = d["energia"] * encendido
		m.albedo_color.a = d["alfa"] * clampf(encendido, 0.0, 1.0)
	neon_luz.light_energy = 2.4 * encendido
	# tren: dentro del 0 (z=-24) sale hacia la cámara y pasa de largo
	var avance := clampf((t - 0.9) / 3.9, 0.0, 1.0)
	var suave := avance * avance * (3.0 - 2.0 * avance)
	tren_intro.position = Vector3(0, 0.02 * sin(t * 31.0) * avance, lerpf(-24.0, 15.5, suave))
	tren_intro.visible = t > 0.55 and t < 5.15
	faro_intro.light_energy = 3.2 * clampf(avance * 2.2, 0.0, 1.0) * (1.0 if t < 4.9 else maxf(0.0, 1.0 - (t - 4.9) / 0.4))
	# cámara: leve empuje y vibración al pasar el tren
	intro_cam.position = Vector3(sin(t * 23.0) * 0.03 * avance, 1.7 + sin(t * 19.0) * 0.02 * avance,
		13.5 - clampf(t / 6.5, 0.0, 1.0) * 1.6)
	intro_cam.look_at(intro_nodo.global_position + Vector3(0, 1.95, 0), Vector3.UP)
	# título tras la desaparición
	if lbl_titulo_intro:
		var a := clampf((t - 5.25) / 0.7, 0.0, 1.0)
		lbl_titulo_intro.modulate.a = a
		var li := hud.get_node_or_null("LogoIntro") as TextureRect
		if li:
			li.modulate.a = a
		lbl_saltar.modulate.a = 0.55 if t < 5.0 else 0.0

func _mostrar_menu() -> void:
	estado = "menu"
	panel_menu.visible = true
	for c in controles_hud:
		c.visible = false
	lbl_objetivo.text = ""

func _empezar() -> void:
	if estado == "intro":
		_terminar_intro()
	estado = "juego"
	panel_menu.visible = false
	for c in controles_hud:
		c.visible = true
	_radio("intro", "📻 Abel: «¿Me escuchas? Todos duermen… menos tú. Busca notas.»")
	_actualizar_objetivo()

func _actualizar_objetivo() -> void:
	if estado == "fin":
		objetivo = "Despertaste. Fin del viaje."
	elif jugador.global_position.z < -50.2:
		objetivo = "Vagón 0: sigue tu linterna hasta la lámpara."
	elif jugador.global_position.z < -34.2:
		objetivo = "Lee las letras tras los asientos y abre la puerta con la palabra."
	elif jugador.global_position.z < -12.0:
		objetivo = "¡Corre por el centro hasta la puerta del vagón 3!"
	elif puerta_abierta:
		objetivo = "Cruza al siguiente vagón. Corre por el centro."
	elif notas >= 3 and maleta_abierta:
		objetivo = "Ya tienes las 3 notas. Abre la puerta del fondo."
	elif tiene_llave and not maleta_abierta:
		objetivo = "Abre la maleta cerrada con la llave. Notas: %d/3" % notas
	else:
		objetivo = "Busca notas, una llave y la maleta. Notas: %d/3" % notas
	lbl_objetivo.text = "🎯 " + objetivo

# ---------- audio ----------
func _crear_audio() -> void:
	radio_player = AudioStreamPlayer.new()
	add_child(radio_player)
	sfx = AudioStreamPlayer.new()
	add_child(sfx)
	for ruta in ["res://audio/tren_darrin.ogg", "res://audio/fondo_darrin.ogg"]:
		if ResourceLoader.exists(ruta):
			var p := AudioStreamPlayer.new()
			var st = load(ruta)
			if st is AudioStreamOggVorbis:
				st.loop = true
			p.stream = st
			p.volume_db = -16.0
			add_child(p)
			p.play()

func _radio(clave: String, texto: String) -> void:
	lbl_radio.text = texto
	if radio_dichas.has(clave):
		return
	radio_dichas[clave] = true
	var ruta := "res://audio/radio/" + clave + ".ogg"
	if ResourceLoader.exists(ruta):
		radio_player.stream = load(ruta)
		radio_player.play()

	# audio posicional: agua de la piscina y tren al fondo
	if ResourceLoader.exists("res://audio/sfx/agua_vagon_darrin.ogg"):
		var pa := AudioStreamPlayer3D.new()
		var sta = load("res://audio/sfx/agua_vagon_darrin.ogg")
		if sta is AudioStreamOggVorbis:
			sta.loop = true
		pa.stream = sta
		pa.position = Vector3(0, 0.4, -23)
		pa.max_distance = 26.0
		pa.volume_db = -10.0
		add_child(pa)
		pa.play()

func _sfx(nombre: String) -> void:
	var ruta := "res://audio/sfx/" + nombre + ".wav"
	if ResourceLoader.exists(ruta):
		sfx.stream = load(ruta)
		sfx.play()

# ---------- entrada táctil ----------
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			if estado == "intro":
				_terminar_intro()
				return
			if estado in ["menu", "clave", "viejo", "fin"]:
				return  # los botones reciben el toque
			if estado == "nota":
				panel_nota.visible = false
				estado = "juego"
				_actualizar_objetivo()
				return
			if estado == "objeto":
				_cerrar_objeto()
				return
			if estado != "juego":
				return
			var p := e.position
			if p.x < 420 and p.y > 380:
				joy_touch = e.index
				joy_base = p
			elif p.x > 1080 and p.y > 470 and p.y < 590:
				_accion()
			elif p.x > 1140 and p.y >= 590:
				luz_on = not luz_on
				linterna.light_energy = 2.2 if luz_on else 0.0
				_sfx("clic")
			elif p.x > 960 and p.y >= 590:
				run_touch = e.index
				corriendo = true
			else:
				look_touch = e.index
				look_last = p
		else:
			if e.index == joy_touch:
				joy_touch = -1
				joy_vec = Vector2.ZERO
			if e.index == look_touch:
				look_touch = -1
			if e.index == run_touch:
				run_touch = -1
				corriendo = false
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == joy_touch:
			var v := (d.position - joy_base) / 90.0
			joy_vec = v.limit_length(1.0)
		elif d.index == look_touch:
			yaw -= d.relative.x * 0.0042
			pitch = clampf(pitch - d.relative.y * 0.0042, -1.2, 1.2)
			ang_vel = minf(1.0, absf(d.relative.x) / 28.0)
	elif event is InputEventKey and event.pressed and not event.echo:
		if estado == "intro":
			_terminar_intro()
		elif estado == "menu":
			if event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
				_empezar()
		elif estado == "nota":
			panel_nota.visible = false
			estado = "juego"
		elif estado == "clave":
			if event.keycode == KEY_ESCAPE:
				_cerrar_clave()
			elif event.keycode == KEY_BACKSPACE:
				clave_texto = clave_texto.left(maxi(0, clave_texto.length() - 1))
				_refrescar_clave()
			elif event.keycode == KEY_ENTER:
				_probar_clave()
			elif event.unicode >= 97 and event.unicode <= 122:
				_tecla_clave(String.chr(event.unicode).to_upper())
			elif event.unicode >= 65 and event.unicode <= 90:
				_tecla_clave(String.chr(event.unicode))
		elif event.keycode == KEY_E or event.keycode == KEY_SPACE:
			_accion()
		elif event.keycode == KEY_F:
			luz_on = not luz_on
			linterna.light_energy = 2.2 if luz_on else 0.0

func _mostrar_objeto(ruta: String, texto: String) -> void:
	if ResourceLoader.exists(ruta):
		img_objeto.texture = load(ruta)
	img_objeto.material = null
	img_objeto.rotation = 0.0
	img_objeto.scale = Vector2.ONE
	lbl_objeto.text = texto
	panel_objeto.visible = true
	estado = "objeto"

func _cerrar_objeto() -> void:
	if objeto_bloqueado:
		return
	panel_objeto.visible = false
	estado = "juego"
	_actualizar_objetivo()

func _animar_maletin() -> void:
	objeto_bloqueado = true
	_mostrar_objeto("res://textures/maletin_cerrado.png", "El maletín…")
	_sfx("clic")
	await get_tree().create_timer(0.55).timeout
	img_objeto.texture = load("res://textures/maletin_entreabierto.png")
	lbl_objeto.text = "Se abre…"
	_sfx("clic")
	await get_tree().create_timer(0.65).timeout
	img_objeto.texture = load("res://textures/maletin_abierto.png")
	lbl_objeto.text = "¡Dentro hay una nota!"
	await get_tree().create_timer(1.0).timeout
	objeto_bloqueado = false
	panel_objeto.visible = false
	_leer_nota("nota2")

# DESPERTAR: rostro grande convulsionando con glitch fuerte, luego duerme
func _despertar(i: int) -> void:
	var d: Dictionary = dormidos[i]
	var tex := "res://textures/rostro_dormido.png"
	if int(d["tipo"]) == 1: tex = "res://textures/rostro_grito1.png"
	elif int(d["tipo"]) == 2: tex = "res://textures/rostro_grito2.png"
	_mostrar_objeto(tex, "¡DESPIERTA!")
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float fuerza = 1.0;
float hash1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float paso = floor(TIME * 30.0);
	float banda = floor(uv.y * 26.0);
	uv.x += (hash1(banda * 3.7 + paso) - 0.5) * 0.22 * fuerza * step(0.4, hash1(banda + paso));
	uv.x += (hash1(paso * 1.3) - 0.5) * 0.06 * fuerza;
	uv.y += (hash1(paso * 2.1) - 0.5) * 0.03 * fuerza;
	float rgb = 0.02 * fuerza;
	vec4 col;
	col.r = texture(TEXTURE, uv + vec2(rgb, 0.0)).r;
	col.g = texture(TEXTURE, uv).g;
	col.b = texture(TEXTURE, uv - vec2(rgb, 0.0)).b;
	col.a = texture(TEXTURE, uv).a;
	COLOR = col;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	img_objeto.material = mat
	despertar_t = 2.4
	sacudida = 1.0
	_sfx("fallo")
	_radio("atrapado", "📻 Abel: «¡No lo despiertes! El tren escucha…»")


func _accion() -> void:
	if estado != "juego":
		return
	if cerca_id == "":
		if cerca_dormido >= 0:
			_sfx("clic")
			_despertar(cerca_dormido)
		return
	_sfx("clic")
	match cerca_id:
		"nota1", "nota3":
			_leer_nota(cerca_id)
		"nota2":
			_leer_nota("nota2")
		"foto":
			_desactivar("foto")
			_mostrar_objeto("res://textures/foto_viejo_tren.png", "El viejo… junto a este tren. ¿De cuándo es esta foto?")
			_radio("nota", "📻 Abel: «Esa foto no debería existir. Sigue, no te detengas.»")
		"llave":
			tiene_llave = true
			lbl_inventario.text = "🔑"
			_desactivar("llave")
			_mostrar_objeto("res://textures/llave_grande.png", "¡Una llave!  ·  toca para guardarla")
			_radio("llave", "📻 Abel: «Una llave. Prueba la maleta cerrada.»")
			_actualizar_objetivo()
		"maleta":
			if maleta_abierta:
				return
			if not tiene_llave:
				lbl_radio.text = "🔒 Cerrada con llave. Busca entre los asientos."
				_sfx("fallo")
				_mostrar_objeto("res://textures/maletin_cerrado.png", "🔒 Cerrado con llave  ·  toca para seguir")
				return
			maleta_abierta = true
			_desactivar("maleta")
			lbl_radio.text = "📻 Dentro hay otra nota…"
			_actualizar_objetivo()
			_animar_maletin()
		"puerta":
			if puerta_abierta:
				return
			if notas >= 3 and maleta_abierta:
				puerta_abierta = true
				puerta_col.disabled = true
				var tw := create_tween()
				tw.tween_property(puerta1, "position:x", -1.05, 1.4)
				_sfx("frenazo")
				_radio("puerta", "📻 Abel: «La puerta cedió. Corre por el centro. No toques el agua.»")
				_actualizar_objetivo()
			else:
				lbl_radio.text = "🔒 No cede. Faltan notas (%d/3) o abrir la maleta." % notas
				_sfx("fallo")
		"salida":
			if puerta3_abierta:
				return
			puerta3_abierta = true
			puerta3_col.disabled = true
			var tw3 := create_tween()
			tw3.tween_property(puerta3, "position:x", -1.15, 1.4)
			_sfx("frenazo")
			_radio("vagon3", "📻 Abel: «Vagón tres. Lee las letras detrás de los asientos, en orden.»")
			_actualizar_objetivo()
		"clave":
			if clave_abierta:
				return
			estado = "clave"
			clave_texto = ""
			_refrescar_clave()
			panel_clave.visible = true
		"viejo":
			estado = "viejo"
			pregunta_idx = 0
			_mostrar_pregunta()
			panel_viejo.visible = true

func _leer_nota(id: String) -> void:
	notas += 1
	_desactivar(id)
	lbl_nota.text = NOTAS_TEXTO[id]
	var ruta_carta := "res://textures/carta_%s.png" % id
	if ResourceLoader.exists(ruta_carta):
		img_carta.texture = load(ruta_carta)
	panel_nota.visible = true
	estado = "nota"
	_radio("nota", "📻 Abel: «Guarda esa nota. El viejo preguntará lo que leíste.»")
	_actualizar_objetivo()

func _desactivar(id: String) -> void:
	for it in interactivos:
		if it["id"] == id:
			it["activo"] = false
	cerca_id = ""

func _atrapado(texto := "") -> void:
	if estado not in ["juego", "viejo", "clave"]:
		return
	estado = "atrapado"
	atrapadas += 1
	_sfx("fallo")
	_radio("atrapado", texto if texto != "" else "📻 Abel: «Te atraparon… Despierta. Otra vez.»")
	var tw := create_tween()
	tw.tween_property(velo, "color:a", 1.0, 0.7)
	tw.tween_callback(func() -> void:
		jugador.global_position = Vector3(0, 0.05, 4.6)
		yaw = 0.0
		pitch = 0.0
		joy_vec = Vector2.ZERO
		estado = "juego"
		_actualizar_objetivo())
	tw.tween_property(velo, "color:a", 0.0, 0.9)

# ---------- bucle ----------
func _physics_process(delta: float) -> void:
	if estado != "juego":
		return
	var entrada := Vector2.ZERO
	entrada.x = joy_vec.x
	entrada.y = joy_vec.y
	if Input.is_key_pressed(KEY_A):
		entrada.x -= 1
	if Input.is_key_pressed(KEY_D):
		entrada.x += 1
	if Input.is_key_pressed(KEY_W):
		entrada.y -= 1
	if Input.is_key_pressed(KEY_S):
		entrada.y += 1
	var correr := corriendo or Input.is_key_pressed(KEY_SHIFT)
	var vel := VEL_CORRER if correr else VEL
	var dir := (Basis(Vector3.UP, yaw) * Vector3(entrada.x, 0, entrada.y))
	if dir.length() > 1.0:
		dir = dir.normalized()
	jugador.velocity.x = dir.x * vel
	jugador.velocity.z = dir.z * vel
	jugador.velocity.y = -9.8 if not jugador.is_on_floor() else -0.5
	jugador.move_and_slide()
	# balanceo de tren + pasos
	tiempo += delta
	var moviendo := dir.length() > 0.15
	var bob := sin(tiempo * (11.0 if correr else 8.0)) * (0.035 if moviendo else 0.006)
	cabeza.position.y = 1.58 + bob
	cabeza.position.x = sin(tiempo * 1.7) * 0.012 + sin(tiempo * 2.1) * 0.004
	cabeza.rotation.z = sin(tiempo * 2.1) * 0.0026 + sin(tiempo * 8.4) * 0.0007
	jugador.rotation.y = yaw
	cabeza.rotation.x = pitch
	# desenfoque de movimiento: FOV + velo según giro/velocidad
	ang_vel = lerpf(ang_vel, 0.0, delta * 5.0)
	var blur := 0.0 if calidad == "BAJA" else clampf(ang_vel * 0.55 + (0.18 if correr and moviendo else 0.0), 0.0, 0.6)
	if blur_rect.material: blur_rect.material.set_shader_parameter("fuerza", (0.45 if calidad == "BAJA" else 1.0) + blur * 1.6)
	cabeza.fov = lerpf(cabeza.fov, 72.0 + (7.0 if correr and moviendo else 0.0) + ang_vel * 4.0, delta * 6.0)
	# red de FPS: baja efectos antes que contenido
	if Engine.get_frames_per_second() < 24 and tiempo > 6.0:
		fps_bajo_t += delta
		if fps_bajo_t > 3.0 and calidad != "BAJA":
			calidad = "FLUIDA" if calidad == "ALTA" else "BAJA"
			_aplicar_calidad()
			fps_bajo_t = 0.0
	else:
		fps_bajo_t = 0.0
	_actualizar_mundo(delta)
	_actualizar_cerca()

func _process(delta: float) -> void:
	if refl_cam and calidad == "ALTA" and estado == "juego" and jugador.global_position.z < -11.0 and jugador.global_position.z > -35.0:
		var cp := cabeza.global_position
		refl_cam.global_position = Vector3(cp.x, -0.24 - cp.y, cp.z)
		var objetivo := cp + (-cabeza.global_transform.basis.z) * 6.0
		objetivo.y = -0.24 - objetivo.y
		refl_cam.look_at(objetivo, Vector3.UP)
		refl_cam.fov = cabeza.fov
	if estado == "intro":
		intro_t += delta
		_aplicar_intro(intro_t)
		if intro_t >= 6.5:
			_terminar_intro()
	# despertar: convulsion del rostro y sacudida de camara del jugador
	if despertar_t > 0.0:
		despertar_t -= delta
		var tt := Time.get_ticks_msec() / 1000.0
		img_objeto.rotation = sin(tt * 47.0) * 0.045
		img_objeto.position = Vector2(sin(tt * 61.0) * 14.0, cos(tt * 53.0) * 10.0)
		var esc := 1.0 + sin(tt * 39.0) * 0.035
		img_objeto.scale = Vector2(esc, esc)
		if despertar_t <= 0.0:
			img_objeto.position = Vector2.ZERO
			img_objeto.rotation = 0.0
			img_objeto.scale = Vector2.ONE
			panel_objeto.visible = false
			estado = "juego"
			lbl_radio.text = "📻 …vuelve a dormir. Como si nada."
	if sacudida > 0.0 and cabeza:
		sacudida = maxf(0.0, sacudida - delta * 0.55)
		var ts := Time.get_ticks_msec() / 1000.0
		cabeza.position.x += sin(ts * 55.0) * 0.02 * sacudida
		cabeza.position.y += cos(ts * 47.0) * 0.016 * sacudida
		cabeza.rotation.z += sin(ts * 43.0) * 0.02 * sacudida
	# dormidos respiran siempre (también en menú se ve el vagón)
	tiempo += delta * 0.0
	var t := Time.get_ticks_msec() / 1000.0
	for d in dormidos:
		var s := sin(t * 0.9 + d["fase"])
		d["torso"].rotation.x = 0.18 + s * 0.022
		d["torso"].scale = Vector3(1.0 + s * 0.012, 1.0, 1.0 + s * 0.02)
		d["cab"].rotation.z += sin(t * 0.35 + d["fase"]) * 0.0004
	# vibración mínima del tren en movimiento: todo al mismo ritmo, sin marear
	var vib := sin(t * 2.1)
	var vib2 := sin(t * 8.4) * 0.25
	for d in dormidos:
		d["torso"].rotation.z = (vib + vib2) * 0.007
	for o in tambaleo:
		var n: Node3D = o["nodo"]
		n.rotation.z = o["rot"].z + sin(t * 2.1 + o["fase"]) * 0.008
		n.position.y = o["pos"].y + absf(sin(t * 4.2 + o["fase"])) * 0.003
	for n in nubes:
		n["nodo"].position.z = n["z0"] + sin(t * 0.14 + n["fase"]) * 0.55
		n["nodo"].position.y = 1.5 + cos(t * 0.11 + n["fase"]) * 0.12

func _actualizar_mundo(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var en_piscina := jugador.global_position.z < -12.0 and jugador.global_position.z > -34.2
	var zjug := jugador.global_position.z
	var zona := 3 if zjug < -50.2 else (2 if zjug < -34.2 else (1 if zjug < -12.0 else 0))
	if zona != zona_actual:
		zona_actual = zona
		_actualizar_objetivo()
	var amb_meta := 0.06 if zjug < -50.2 else (0.34 if zjug < -34.2 else 0.55)
	entorno.ambient_light_energy = lerpf(entorno.ambient_light_energy, amb_meta, delta * 1.5)
	entorno.fog_density = lerpf(entorno.fog_density, 0.09 if zjug < -50.2 else 0.045, delta * 1.5)
	if zjug < -50.4 and not radio_dichas.has("vagon0oscuro"):
		luz_on = true
		linterna.light_energy = 2.2
		_radio("vagon0oscuro", "📻 Abel: «Vagón cero. Oscuridad total: tu linterna es la única guía.»")
		_actualizar_objetivo()
	if en_piscina and not radio_dichas.has("piscina"):
		_radio("piscina", "📻 Abel: «¡Corre por el centro! El agua roja despierta las garras.»")
		_actualizar_objetivo()
	# ciclo del agua: azul -> roja -> azul
	ciclo_agua += delta
	var fase := fmod(ciclo_agua, 14.0)
	var meta_rojo := 1.0 if fase > 6.0 and fase < 11.0 else 0.0
	agua_roja = lerpf(agua_roja, meta_rojo, delta * 0.8)
	for m in agua_mats:
		m.set_shader_parameter("rojo", agua_roja)
	# sombras nadan
	for s in sombras_agua:
		var n: Node3D = s["nodo"]
		n.position.z += sin(t * 0.4 + s["fase"]) * delta * s["vel"] * 2.2
		n.position.x = 1.78 * s["lado"] + sin(t * 0.7 + s["fase"]) * 0.45
		n.position.z = clampf(n.position.z, -33.0, -13.0)
	# garras: emergen con agua roja o cercanía; atrapan fuera del centro
	for g in garras:
		var dz := absf(jugador.global_position.z - g["z"])
		var quiere := 1.0 if (agua_roja > 0.55 and dz < 4.5) or dz < 1.6 else 0.0
		g["activa"] = lerpf(g["activa"], quiere, delta * 1.6)
		var n: Node3D = g["nodo"]
		n.position.y = -1.15 + g["activa"] * 1.05 + sin(t * 2.4 + g["fase"]) * 0.06 * g["activa"]
		n.rotation.z = sin(t * 1.8 + g["fase"]) * 0.12 * g["activa"]
		if en_piscina and g["activa"] > 0.75 and dz < 1.05:
			var fuera_centro := absf(jugador.global_position.x) > 0.42
			var lento := jugador.velocity.length() < 3.4
			if fuera_centro or (lento and agua_roja > 0.7 and dz < 0.65):
				_atrapado()
				return
	# caer al agua (fuera del pasillo) también atrapa
	if en_piscina and absf(jugador.global_position.x) > 0.95:
		_atrapado()

func _actualizar_cerca() -> void:
	cerca_id = ""
	var mejor := 1.9
	for it in interactivos:
		if not it["activo"]:
			continue
		var d := jugador.global_position.distance_to(it["pos"])
		if d < mejor:
			mejor = d
			cerca_id = it["id"]
			lbl_prompt.text = "✋ " + it["texto"] + "  [ACCIÓN]"
	cerca_dormido = -1
	if cerca_id == "":
		var mejor_d := 1.75
		for i in range(dormidos.size()):
			var dd := jugador.global_position.distance_to(dormidos[i]["pos"] + Vector3(0, 0.6, 0))
			if dd < mejor_d:
				mejor_d = dd
				cerca_dormido = i
		lbl_prompt.text = "✋ DESPERTAR  [ACCIÓN]" if cerca_dormido >= 0 else ""

# ---------- vagón 3: letras tras los asientos ----------
func _crear_vagon3() -> void:
	var m_pared := _mat("pared.png", "pared", Color(0.92, 0.95, 0.9), 0.9, 0.0, 0.5)
	var m_suelo := _mat("suelo.png", "suelo", Color(0.5, 0.46, 0.42))
	var m_techo := _mat("techo.png", "techo", Color(0.55, 0.5, 0.46))
	var m_asiento := _mat("asiento.png", "asiento", Color.WHITE, 0.95, 0.0, 1.3)
	var m_metal := _mat("puerta.png", "puerta", Color(0.6, 0.58, 0.55), 0.5, 0.65)
	# z -34.2 .. -50.2
	_caja(self, Vector3(0, -0.1, -42.2), Vector3(3.4, 0.2, 16.2), m_suelo)
	_caja(self, Vector3(0, 2.7, -42.2), Vector3(3.4, 0.2, 16.2), m_techo)
	for lado in [-1.0, 1.0]:
		_caja(self, Vector3(1.65 * lado, 0.5, -42.2), Vector3(0.15, 1.0, 16.2), m_pared)
		_caja(self, Vector3(1.65 * lado, 2.35, -42.2), Vector3(0.15, 0.7, 16.2), m_pared)
		for i in range(7):
			var z := -35.6 - i * 2.3
			_caja(self, Vector3(1.65 * lado, 1.5, z + 1.05), Vector3(0.15, 1.0, 0.35), m_pared)
			var m_niebla := StandardMaterial3D.new()
			m_niebla.albedo_color = Color(0.3, 0.38, 0.52)
			m_niebla.emission_enabled = true
			m_niebla.emission = Color(0.2, 0.3, 0.48)
			m_niebla.emission_energy_multiplier = 0.35
			_caja(self, Vector3(1.66 * lado, 1.5, z), Vector3(0.04, 1.0, 1.75), m_niebla, false, "cristal_niebla3")
	# pared frontal con puerta de clave (z=-50.2)
	_caja(self, Vector3(-1.15, 1.35, -50.2), Vector3(1.1, 2.7, 0.2), m_pared)
	_caja(self, Vector3(1.15, 1.35, -50.2), Vector3(1.1, 2.7, 0.2), m_pared)
	_caja(self, Vector3(0, 2.45, -50.2), Vector3(1.2, 0.5, 0.2), m_pared)
	puerta0 = Node3D.new()
	puerta0.position = Vector3(0, 0, -50.2)
	add_child(puerta0)
	_caja(puerta0, Vector3(0, 1.1, 0), Vector3(1.15, 2.2, 0.12), m_metal, false, "puerta0_hoja")
	var sb0 := StaticBody3D.new()
	sb0.collision_layer = 1
	puerta0_col = CollisionShape3D.new()
	var bs0 := BoxShape3D.new()
	bs0.size = Vector3(1.15, 2.2, 0.2)
	puerta0_col.shape = bs0
	puerta0_col.position = Vector3(0, 1.1, 0)
	sb0.add_child(puerta0_col)
	puerta0.add_child(sb0)
	_etiqueta3d(Vector3(0, 2.32, -50.05), "VAGÓN 0", Color(0.95, 0.25, 0.25))
	# pantalla de claves junto a la puerta (emisiva)
	var m_pant := StandardMaterial3D.new()
	m_pant.albedo_color = Color(0.05, 0.2, 0.12)
	m_pant.emission_enabled = true
	m_pant.emission = Color(0.15, 0.9, 0.45)
	m_pant.emission_energy_multiplier = 0.8
	_caja(self, Vector3(0.85, 1.35, -50.05), Vector3(0.34, 0.5, 0.06), m_pant, false, "pantalla_claves")
	_etiqueta3d(Vector3(0.85, 1.72, -49.95), "CLAVE", Color(0.4, 1.0, 0.6), 0.0, 0.0022)
	_interactivo("clave", Vector3(0.6, 1.2, -49.4), "Pantalla de claves")
	# luces tenues rojizas
	for z in [-38.0, -44.0, -49.0]:
		var l := OmniLight3D.new()
		l.position = Vector3(0, 2.45, z)
		l.light_color = Color(1.0, 0.55, 0.4)
		l.light_energy = 0.8
		l.omni_range = 5.0
		add_child(l)
	# asientos + dormidos + letras en orden (izquierda, derecha por fila)
	var ropas := [Color(0.3, 0.28, 0.4), Color(0.42, 0.3, 0.28), Color(0.28, 0.38, 0.32)]
	var pieles := [Color(0.8, 0.6, 0.46), Color(0.62, 0.44, 0.32)]
	var idx := 0
	for fila in range(6):
		var z := -37.0 - fila * 2.05
		for lado in [-1.0, 1.0]:
			var x: float = 1.05 * lado
			_caja(self, Vector3(x, 0.45, z), Vector3(1.05, 0.18, 0.85), m_asiento)
			_caja(self, Vector3(x, 0.82, z + 0.48), Vector3(1.05, 0.78, 0.16), m_asiento)
			_caja(self, Vector3(x, 0.22, z), Vector3(0.9, 0.44, 0.7), m_metal)
			if idx % 3 != 2:
				_dormido(Vector3(x, 0.54, z - 0.05), ropas[idx % 3], pieles[idx % 2], idx + 20, (idx % 2) + 1)
			if idx < PALABRA_CLAVE.length():
				_letra_desgastada(Vector3(x * 0.8, 0.95, z + 0.575), idx)
			idx += 1
	_etiqueta3d(Vector3(0, 2.25, -35.2), "LEE DETRÁS DE LOS ASIENTOS", Color(0.9, 0.8, 0.65), 0.0, 0.0028)
	# foto antigua del viejo junto al tren, sobre un asiento
	var foto := MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(0.34, 0.44)
	foto.mesh = fq
	foto.position = Vector3(-0.82, 0.72, -43.4)
	foto.rotation = Vector3(-0.5, 0.35, 0.08)
	var m_foto := StandardMaterial3D.new()
	m_foto.albedo_color = Color(0.92, 0.9, 0.86)
	if ResourceLoader.exists("res://textures/foto_viejo_tren.png"):
		m_foto.albedo_texture = load("res://textures/foto_viejo_tren.png")
		m_foto.emission_enabled = true
		m_foto.emission = Color(0.9, 0.9, 0.88)
		m_foto.emission_texture = m_foto.albedo_texture
		m_foto.emission_energy_multiplier = 0.22
	foto.material_override = m_foto
	add_child(foto)
	_interactivo("foto", Vector3(-0.6, 0.72, -43.4), "Mirar la foto antigua")

# ---------- vagón 0: oscuridad, linterna, viejo de la lámpara ----------
func _crear_vagon0() -> void:
	var m_pared := _mat("pared.png", "pared", Color(0.32, 0.36, 0.34), 0.9, 0.0, 0.5)
	var m_suelo := _mat("suelo.png", "suelo", Color(0.3, 0.3, 0.32))
	var m_techo := _mat("techo.png", "techo", Color(0.3, 0.3, 0.32))
	var m_metal := _mat("puerta.png", "puerta", Color(0.4, 0.42, 0.45), 0.5, 0.65)
	var m_cuero := _mat("cuero.png", "cuero", Color(0.8, 0.75, 0.7), 0.7, 0.0, 1.5)
	# z -50.2 .. -68.2, sin luces de techo: solo linterna y lámpara final
	_caja(self, Vector3(0, -0.1, -59.2), Vector3(3.4, 0.2, 18.2), m_suelo)
	_caja(self, Vector3(0, 2.7, -59.2), Vector3(3.4, 0.2, 18.2), m_techo)
	for lado in [-1.0, 1.0]:
		_caja(self, Vector3(1.65 * lado, 1.35, -59.2), Vector3(0.15, 2.7, 18.2), m_pared)
	_caja(self, Vector3(0, 1.35, -68.2), Vector3(3.4, 2.7, 0.2), m_pared)
	# obstáculos: cajas y maletas de cuero, hueco alterno para pasar
	var obstaculos := [[-0.85, -53.0], [0.85, -55.5], [-0.85, -58.0], [0.85, -60.5], [-0.85, -63.0]]
	for o in obstaculos:
		_caja(self, Vector3(o[0], 0.55, o[1]), Vector3(1.5, 1.1, 0.8), m_cuero, true, "caja_oscura")
		_caja(self, Vector3(o[0], 1.32, o[1]), Vector3(1.1, 0.45, 0.65), m_metal, true, "caja_oscura2")
	# desvíos falsos: puertas selladas con un 0
	for d in [[-1.56, -56.8, 90.0], [1.56, -61.8, -90.0]]:
		_caja(self, Vector3(d[0], 1.1, d[1]), Vector3(0.06, 2.2, 1.0), m_metal, false, "puerta_sellada")
		_etiqueta3d(Vector3(d[0] * 0.94, 1.45, d[1]), "0", Color(0.9, 0.2, 0.2), d[2], 0.006)
	# polvo/humo en la oscuridad
	_particulas(Vector3(0, 1.4, -59), Vector3(1.3, 1.0, 8.0), 200, Color(0.6, 0.62, 0.68, 0.3), 0.03, 0.04)
	# zona de la lámpara
	var m_madera := _mat("", "", Color(0.42, 0.3, 0.18), 0.9)
	_cil(self, Vector3(0.95, 0.8, -66.6), 0.035, 1.6, m_metal)
	var m_pantalla := StandardMaterial3D.new()
	m_pantalla.albedo_color = Color(0.95, 0.75, 0.45)
	m_pantalla.emission_enabled = true
	m_pantalla.emission = Color(1.0, 0.72, 0.38)
	m_pantalla.emission_energy_multiplier = 1.6
	_cil(self, Vector3(0.95, 1.68, -66.6), 0.24, 0.3, m_pantalla)
	var lampara := OmniLight3D.new()
	lampara.position = Vector3(0.95, 1.6, -66.6)
	lampara.light_color = Color(1.0, 0.74, 0.42)
	lampara.light_energy = 1.9
	lampara.omni_range = 6.5
	add_child(lampara)
	# el viejo sentado en silla de madera, de frente al jugador
	var viejo := Node3D.new()
	viejo.position = Vector3(0, 0, -67.2)
	add_child(viejo)
	_caja(viejo, Vector3(0, 0.46, 0), Vector3(0.52, 0.07, 0.5), m_madera, false, "silla_asiento")
	_caja(viejo, Vector3(0, 0.95, -0.24), Vector3(0.52, 1.0, 0.06), m_madera, false, "silla_respaldo")
	for px in [-0.22, 0.22]:
		for pz in [-0.2, 0.2]:
			_caja(viejo, Vector3(px, 0.23, pz), Vector3(0.06, 0.46, 0.06), m_madera, false, "silla_pata")
	var m_tunica := _mat("cuero.png", "cuero", Color(0.55, 0.5, 0.48), 0.85, 0.0, 1.2)
	var m_piel := _mat("", "", Color(0.78, 0.6, 0.46), 0.8)
	var m_barba := _mat("", "", Color(0.88, 0.88, 0.9), 0.95)
	_esfera(viejo, Vector3(0, 0.55, 0), 0.19, m_tunica, Vector3(1.15, 0.75, 0.95), 16)   # pelvis
	_esfera(viejo, Vector3(0, 0.82, 0), 0.2, m_tunica, Vector3(1.1, 1.15, 0.85), 16)    # abdomen
	_esfera(viejo, Vector3(0, 1.14, 0.01), 0.21, m_tunica, Vector3(1.25, 1.0, 0.88), 18) # pecho/hombros
	_cil(viejo, Vector3(0, 1.36, 0.01), 0.055, 0.14, m_piel)  # cuello
	_esfera(viejo, Vector3(0, 1.48, 0), 0.16, m_piel, Vector3(0.92, 1.08, 0.98))
	_esfera(viejo, Vector3(0, 1.3, 0.1), 0.14, m_barba, Vector3(0.85, 1.35, 0.8))  # barba blanca
	_esfera(viejo, Vector3(0, 1.58, -0.03), 0.155, m_barba, Vector3(0.95, 0.7, 0.95))  # pelo blanco
	# ojos rojos brillantes del viejo (referencia de Darrin, creado en casa):
	# cuencas oscuras hundidas, iris rojo emisivo, pupila negra, cejas fruncidas
	var m_cuenca := _mat("", "", Color(0.05, 0.04, 0.04), 0.95)
	var m_ojo_rojo := StandardMaterial3D.new()
	m_ojo_rojo.albedo_color = Color(0.75, 0.02, 0.02)
	m_ojo_rojo.emission_enabled = true
	m_ojo_rojo.emission = Color(1.0, 0.03, 0.03)
	m_ojo_rojo.emission_energy_multiplier = 3.2
	m_ojo_rojo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var m_pupila := _mat("", "", Color(0.01, 0.01, 0.01), 0.4)
	for lado in [-1.0, 1.0]:
		_esfera(viejo, Vector3(0.058 * lado, 1.525, 0.128), 0.037, m_cuenca, Vector3(1.25, 0.95, 0.55), 18)
		_esfera(viejo, Vector3(0.058 * lado, 1.52, 0.145), 0.024, m_ojo_rojo, Vector3(1.0, 1.05, 0.6), 18)
		_esfera(viejo, Vector3(0.058 * lado, 1.52, 0.163), 0.0105, m_pupila, Vector3(1.0, 1.15, 0.5), 12)
		var ceja := _caja(viejo, Vector3(0.062 * lado, 1.575, 0.135), Vector3(0.085, 0.02, 0.03), m_barba, false, "ceja")
		ceja.rotation.z = -0.38 * lado  # fruncidas hacia el centro
	var luz_ojos := OmniLight3D.new()
	luz_ojos.position = Vector3(0, 1.52, 0.32)
	luz_ojos.light_color = Color(1.0, 0.08, 0.05)
	luz_ojos.light_energy = 0.45
	luz_ojos.omni_range = 1.4
	viejo.add_child(luz_ojos)
	for lado in [-1.0, 1.0]:
		var hombro_v := Vector3(0.26 * lado, 1.22, 0.02)
		_esfera(viejo, hombro_v, 0.09, m_tunica, Vector3.ONE, 14)
		var codo_v := Vector3(0.34 * lado, 0.92, 0.1)
		var muneca_v := Vector3(0.2 * lado, 0.66, 0.34)
		_miembro(viejo, hombro_v, codo_v, 0.065, m_tunica)
		_esfera(viejo, codo_v, 0.057, m_tunica, Vector3.ONE, 12)
		_miembro(viejo, codo_v, muneca_v, 0.05, m_tunica)
		_mano(viejo, muneca_v + Vector3(-0.02 * lado, -0.02, 0.05), m_piel, lado, 3.14)
		var cadera_v := Vector3(0.13 * lado, 0.52, 0.08)
		var rodilla_v := Vector3(0.16 * lado, 0.5, 0.5)
		var tobillo_v := Vector3(0.16 * lado, 0.06, 0.52)
		_miembro(viejo, cadera_v, rodilla_v, 0.085, m_tunica)
		_esfera(viejo, rodilla_v, 0.072, m_tunica, Vector3.ONE, 12)
		_miembro(viejo, rodilla_v, tobillo_v, 0.06, m_tunica)
		_esfera(viejo, Vector3(tobillo_v.x, 0.04, 0.62), 0.075, _mat("", "", Color(0.09, 0.09, 0.1), 0.55),
			Vector3(0.78, 0.5, 1.75), 12)
	_interactivo("viejo", Vector3(0, 1.1, -66.3), "Hablar con el viejo de la lámpara")

# ---------- paneles: pantalla de claves + preguntas del viejo ----------
func _boton_panel(padre: Control, texto: String, pos: Vector2, tam: Vector2, accion: Callable, fuente := 34) -> Button:
	var b := Button.new()
	b.text = texto
	b.position = pos
	b.size = tam
	b.add_theme_font_size_override("font_size", fuente)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.02, 0.08, 0.05, 0.92)
	estilo.border_color = Color(0.2, 0.95, 0.5, 0.95)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(10)
	b.add_theme_stylebox_override("normal", estilo)
	var estilo_p := estilo.duplicate() as StyleBoxFlat
	estilo_p.bg_color = Color(0.05, 0.35, 0.16, 0.98)
	b.add_theme_stylebox_override("pressed", estilo_p)
	b.add_theme_stylebox_override("hover", estilo_p)
	b.add_theme_color_override("font_color", Color(0.85, 1.0, 0.9))
	b.pressed.connect(accion)
	padre.add_child(b)
	return b

func _crear_paneles_extra() -> void:
	# pantalla de claves
	panel_clave = Control.new()
	panel_clave.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_clave.visible = false
	hud.add_child(panel_clave)
	var cf := ColorRect.new()
	cf.color = Color(0.01, 0.03, 0.02, 0.96)
	cf.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_clave.add_child(cf)
	var ct := Label.new()
	ct.text = "PANTALLA DE CLAVES — escribe la palabra de los asientos"
	ct.position = Vector2(240, 36)
	ct.add_theme_font_size_override("font_size", 32)
	ct.add_theme_color_override("font_color", Color(0.5, 1.0, 0.7))
	panel_clave.add_child(ct)
	lbl_clave = Label.new()
	lbl_clave.position = Vector2(340, 96)
	lbl_clave.add_theme_font_size_override("font_size", 54)
	lbl_clave.add_theme_color_override("font_color", Color(0.9, 1.0, 0.92))
	panel_clave.add_child(lbl_clave)
	var letras := "ABCDEFGHIJKLMNÑOPQRSTUVWXYZ"
	for i in range(letras.length()):
		var letra: String = letras[i]
		var col := i % 9
		var fila := i / 9
		_boton_panel(panel_clave, letra, Vector2(170 + col * 106, 190 + fila * 92), Vector2(94, 80),
			func() -> void: _tecla_clave(letra), 36)
	_boton_panel(panel_clave, "BORRAR", Vector2(300, 486), Vector2(210, 80), func() -> void:
		clave_texto = clave_texto.left(maxi(0, clave_texto.length() - 1))
		_refrescar_clave())
	_boton_panel(panel_clave, "ABRIR", Vector2(535, 486), Vector2(210, 80), func() -> void: _probar_clave())
	_boton_panel(panel_clave, "CERRAR", Vector2(770, 486), Vector2(210, 80), func() -> void: _cerrar_clave())
	# preguntas del viejo
	panel_viejo = Control.new()
	panel_viejo.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_viejo.visible = false
	hud.add_child(panel_viejo)
	var vf := ColorRect.new()
	vf.color = Color(0.03, 0.025, 0.015, 0.94)
	vf.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_viejo.add_child(vf)
	lbl_pregunta = Label.new()
	lbl_pregunta.position = Vector2(190, 110)
	lbl_pregunta.size = Vector2(900, 160)
	lbl_pregunta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_pregunta.add_theme_font_size_override("font_size", 38)
	lbl_pregunta.add_theme_color_override("font_color", Color(0.98, 0.92, 0.8))
	panel_viejo.add_child(lbl_pregunta)
	for i in range(3):
		var idx_op := i
		btn_opciones.append(_boton_panel(panel_viejo, "", Vector2(290, 300 + i * 112), Vector2(700, 92),
			func() -> void: _responder(idx_op), 36))
	# botón en panel final
	_boton_panel(panel_fin, "JUGAR OTRA VEZ", Vector2(440, 520), Vector2(400, 88),
		func() -> void: get_tree().reload_current_scene(), 36)

func _refrescar_clave() -> void:
	var mostrado := clave_texto
	for i in range(PALABRA_CLAVE.length() - clave_texto.length()):
		mostrado += " _"
	lbl_clave.text = mostrado

func _tecla_clave(letra: String) -> void:
	if clave_texto.length() >= PALABRA_CLAVE.length():
		return
	clave_texto += letra
	_sfx("clic")
	_refrescar_clave()

func _cerrar_clave() -> void:
	panel_clave.visible = false
	estado = "juego"

func _probar_clave() -> void:
	if clave_texto == PALABRA_CLAVE:
		clave_abierta = true
		panel_clave.visible = false
		estado = "juego"
		puerta0_col.disabled = true
		var tw := create_tween()
		tw.tween_property(puerta0, "position:x", -1.1, 1.4)
		_sfx("frenazo")
		_radio("claveok", "📻 Abel: «DESPIERTA. La puerta del vagón cero se abrió. Enciende tu linterna.»")
		_actualizar_objetivo()
	else:
		clave_intentos += 1
		_sfx("fallo")
		clave_texto = ""
		_refrescar_clave()
		if clave_intentos >= 3:
			clave_intentos = 0
			panel_clave.visible = false
			_atrapado("📻 Abel: «¡El humo! La clave falló tres veces… Despierta en el vagón uno.»")
		else:
			lbl_radio.text = "🔒 Clave incorrecta (%d/3). Lee las letras tras los asientos." % clave_intentos

func _mostrar_pregunta() -> void:
	var p: Array = PREGUNTAS[pregunta_idx]
	lbl_pregunta.text = "Pregunta %d de 3\n%s" % [pregunta_idx + 1, p[0]]
	for i in range(3):
		btn_opciones[i].text = p[1][i]

func _responder(idx_op: int) -> void:
	var p: Array = PREGUNTAS[pregunta_idx]
	if idx_op != int(p[2]):
		panel_viejo.visible = false
		_sfx("fallo")
		_atrapado("📻 Abel: «Respuesta incorrecta. El humo te consume… Despierta en el vagón uno.»")
		return
	_sfx("clic")
	pregunta_idx += 1
	if pregunta_idx >= PREGUNTAS.size():
		panel_viejo.visible = false
		estado = "fin"
		var ft := panel_fin.get_child(1) as Label
		if ft:
			ft.text = "DESPERTASTE\n\nEl viejo apaga la lámpara y sonríe.\nEl tren se detiene. Los dormidos abren los ojos.\n\nGracias por jugar VAGÓN 0."
		panel_fin.visible = true
		_radio("final", "📻 Abel: «Lo lograste. Todos despiertan… menos el tren.»")
		_actualizar_objetivo()
	else:
		_mostrar_pregunta()

# ---------- 12 técnicas (puente IA de Darrin), mobile_safe gama baja ----------
## 1 noise procedural · 2 normal · 3 roughness · 4 AO (PBR en _mat)
## 5 SSS aprox shader/rim (Compatibility; SSS real es Forward+) · 6 caustics
## 7 fresnel · 8 emissive+bloom · 9 sombras direccionales · 10 reflection probe
## 11 fog · 12 ACES. Reflejo planar SubViewport solo piscina en ALTA.
func apply_all_12_techniques(mobile_safe := true) -> void:
	if tecnicas_aplicadas:
		return
	tecnicas_aplicadas = true
	# 11 fog + 12 ACES + 8 bloom (ya en ambiente; reforzar mobile-safe)
	entorno.tonemap_mode = Environment.TONE_MAPPER_ACES
	entorno.fog_enabled = true
	entorno.glow_enabled = true
	entorno.glow_intensity = 0.3 if mobile_safe else 0.5
	entorno.glow_strength = 0.65 if mobile_safe else 0.9
	# 9 luz direccional con sombras (solo ALTA las activa; BAJA oculta)
	luz_direccional = DirectionalLight3D.new()
	luz_direccional.light_color = Color(0.75, 0.82, 0.95)
	luz_direccional.light_energy = 0.35
	luz_direccional.rotation_degrees = Vector3(-52.0, 28.0, 0.0)
	luz_direccional.shadow_enabled = false
	luz_direccional.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	luz_direccional.directional_shadow_max_distance = 40.0
	add_child(luz_direccional)
	# 10 reflection probes: vagón 1 y piscina, captura una vez (barato)
	for datos in [[Vector3(0, 1.6, -2), Vector3(3.2, 2.6, 16.0)], [Vector3(0, 1.8, -23), Vector3(5.6, 3.8, 21.0)]]:
		var sonda := ReflectionProbe.new()
		sonda.position = datos[0]
		sonda.size = datos[1]
		sonda.box_projection = true
		sonda.intensity = 0.55
		sonda.max_distance = 24.0
		sonda.update_mode = ReflectionProbe.UPDATE_ONCE
		sonda.cull_mask = 1
		add_child(sonda)
		sondas_reflejo.append(sonda)
	# reflejo planar piscina: SubViewport 256, cámara espejo, solo ALTA
	refl_viewport = SubViewport.new()
	refl_viewport.size = Vector2i(256, 256) if mobile_safe else Vector2i(512, 512)
	refl_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	refl_viewport.msaa_3d = Viewport.MSAA_DISABLED
	add_child(refl_viewport)
	refl_cam = Camera3D.new()
	refl_cam.cull_mask = 1  # no se ve el agua (capa 2)
	refl_cam.far = 45.0
	refl_viewport.add_child(refl_cam)
	for m in agua_mats:
		m.set_shader_parameter("refl_tex", refl_viewport.get_texture())
		m.set_shader_parameter("refl_fuerza", 0.0)
	_aplicar_calidad()
