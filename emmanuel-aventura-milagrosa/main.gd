extends Node3D

## EMMANUEL — AVENTURA MILAGROSA — FASE B (Hiram / Godot)
## Personajes MPFB (rig game_engine 53 huesos), ambiente completo,
## casas de madera tabla por tabla y cinematicas de entrada / alegria.
## Controles tactiles V1.2 INTACTOS (no regresar su correccion).
## Titulo oficial ordenado por Darrin (doble M en el TITULO).
## Subtitulo Mt 1:23 RVR1960: «Emanuel» con UNA M en la cita biblica.

const TITULO := "EMMANUEL — AVENTURA MILAGROSA"
const SUBTITULO := "«Y llamarás su nombre Emanuel, que traducido es: Dios con nosotros» — Mateo 1:23"
const TXT_MC1052 := "Y Jesús le dijo: Vete, tu fe te ha salvado. Y en seguida recobró la vista, y seguía a Jesús en el camino."
const TXT_JN611 := "Y tomó Jesús aquellos panes, y habiendo dado gracias, los repartió entre los discípulos, y los discípulos entre los que estaban recostados; asimismo de los peces, cuanto querían."
const TXT_MC439 := "Y levantándose, reprendió al viento, y dijo al mar: Calla, enmudece. Y cesó el viento, y se hizo grande bonanza."
const TXT_JN2031 := "Pero estas se han escrito para que creáis que Jesús es el Cristo, el Hijo de Dios, y para que creyendo, tengáis vida en su nombre."
const TXT_MC441 := "¿Quién es éste, que aun el viento y el mar le obedecen?"

const AGUA_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque;
uniform vec4 color_profundo : source_color = vec4(0.05, 0.22, 0.42, 0.93);
uniform vec4 color_cielo : source_color = vec4(0.55, 0.75, 0.95, 1.0);
uniform float agitacion : hint_range(0.0, 1.0) = 0.0;
varying vec3 wp;
void vertex() {
	float t = TIME * (1.2 + agitacion * 3.0);
	float a = 0.09 + agitacion * 0.24;
	VERTEX.y += sin(VERTEX.x * 0.35 + t * 1.7) * a + cos(VERTEX.z * 0.28 + t * 1.3) * a * 0.7;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	// oleaje visible: la normal se perturba con dos ondas que viajan y el
	// fresnel convierte eso en brillo movil sobre el agua (no es un
	// degradado liso)
	vec3 n = normalize(NORMAL + vec3(sin(wp.x * 2.4 + TIME * (1.9 + agitacion * 3.5)) * (0.1 + agitacion * 0.22), 0.0, cos(wp.z * 2.0 - TIME * 1.6) * (0.1 + agitacion * 0.22)));
	float fr = pow(1.0 - max(dot(n, VIEW), 0.0), 2.0);
	float onda = 0.93 + 0.07 * sin(wp.x * 2.0 + TIME * (1.6 + agitacion * 3.0)) * sin(wp.z * 1.7 - TIME * 1.3);
	ALBEDO = mix(color_profundo.rgb, color_cielo.rgb, fr * 0.55) * onda;
	ALPHA = color_profundo.a;
	ROUGHNESS = 0.1 + agitacion * 0.25;
	SPECULAR = 0.7;
}
"""

const PASTO_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 color_top : source_color = vec4(0.42, 0.5, 0.22, 1.0);
uniform vec4 color_base : source_color = vec4(0.27, 0.34, 0.15, 1.0);
void vertex() {
	float h = clamp((VERTEX.y + 0.31) / 0.62, 0.0, 1.0);
	float sway = sin(TIME * 1.8 + MODEL_MATRIX[3][0] * 1.7 + MODEL_MATRIX[3][2] * 2.3) * 0.07 * h;
	VERTEX.x += sway;
	COLOR = mix(color_base, color_top, h) * vec4(COLOR.rgb, 1.0);
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
}
"""

var player: Node3D
var pj := {}            # Jesus MPFB: {nodo, skel, rest, huesos, base_y}
var cam: Camera3D
var cam_yaw := 0.6
var cam_pitch := -0.32
var aura: OmniLight3D
var pulso: OmniLight3D
var anillo: MeshInstance3D
var pulso_t := -1.0
var agua: MeshInstance3D
var agua_mat: ShaderMaterial
var orilla: MeshInstance3D
var cielo_mat: ProceduralSkyMaterial
var usando_hdri := false
var env: Environment
var sol: DirectionalLight3D
var snd_milagro: AudioStreamPlayer
var snd_viento: AudioStreamPlayer
var snd_calma: AudioStreamPlayer
var polvo_ambiente: GPUParticles3D
var polvo_pies: GPUParticles3D
var mat_madera: StandardMaterial3D
var mat_madera_osc: StandardMaterial3D
var mat_roca: StandardMaterial3D

var iniciado := false
var milagros := 0
var hecho := {"bartimeo": false, "panes": false, "tempestad": false}
var seq := ""
var seq_t := 0.0
var tormenta := false
var bartimeo_follow := 0.0
var fase_caminata := 0.0
var fase_bartimeo := 0.0
var player_moviendose := false

var bartimeo: Node3D
var bart := {}
var bartimeo_sentado := true
var discipulo: Node3D
var disc := {}
var discipulo2: Node3D
var disc2 := {}
var nino_panes: Node3D
var nino := {}
var npc_bubbles := {}
var cestas_panes: Node3D
var panes_extra: Node3D
var multitud: Array = []       # de Dictionary (personajes MPFB)
var multitud_nodos: Array = [] # de Node3D (compat: posiciones)
var aldeanos: Array = []       # de Dictionary {d, origen, fase, camina}

# --- cinematicas ---
var cine := ""
var cine_t := 0.0
var cine_dur := 0.0
var cine_lock := false
var cine_cam_ini := Vector3.ZERO
var cine_cam_fin := Vector3.ZERO
var cine_foco := Vector3.ZERO
var cine_texto := ""
var tarjeta_pendiente: Array = []
var entradas_vistas := {}
var cine_bubble_hecha := false
var cine_label: Label

var hud_label: Label
var menu_panel: PanelContainer
var tarjeta: PanelContainer
var tarjeta_texto: Label
var tarjeta_cita: Label
var tarjeta_btn: Button
var controles: CanvasLayer
var joy_vec := Vector2.ZERO
var joy_base: Control
var joy_knob: Control
var joy_activo := false
var joy_touch_index := -1
var joy_mouse_activo := false
var btn_interact: Button
var btn_luz: Button
var forzar_tactil := false

var modo_capture := 0
var modo_autotest := false
var frames := 0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--capture" and i + 1 < args.size():
			modo_capture = int(args[i + 1])
		if args[i] == "--autotest":
			modo_autotest = true
	_construir_mundo()
	_construir_jugador()
	_construir_npcs()
	_construir_ui()
	_construir_sonido()
	if modo_autotest:
		_iniciar()
		_autotest()
	elif modo_capture > 0:
		_iniciar()
		_preparar_captura(modo_capture)
	else:
		_mostrar_menu()
	print("ESCENA_OK titulo=", TITULO)

# ---------------------------------------------------------------- mundo
func _mat(color: Color, rough := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m

func _tex_mat(color_ruta: String, normal_ruta: String, escala: Vector3, tint := Color.WHITE, normal_scale := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var t = load(color_ruta)
	if t:
		m.albedo_texture = t
		m.uv1_scale = escala
	else:
		m.albedo_color = Color(0.6, 0.5, 0.35)
	m.albedo_color = tint
	if normal_ruta != "":
		var n = load(normal_ruta)
		if n:
			m.normal_enabled = true
			m.normal_texture = n
			m.normal_scale = normal_scale
	m.roughness = 1.0
	return m

func _construir_mundo() -> void:
	seed(7)
	# materiales PBR compartidos
	mat_madera = _tex_mat("res://texturas/madera_color.jpg", "res://texturas/madera_normal.jpg", Vector3(1, 1, 1), Color.WHITE, 0.9)
	mat_madera_osc = _tex_mat("res://texturas/madera_color.jpg", "res://texturas/madera_normal.jpg", Vector3(1, 1, 1), Color(0.55, 0.42, 0.3), 0.9)
	mat_roca = _tex_mat("res://texturas/roca_color.jpg", "res://texturas/roca_normal.jpg", Vector3(1.5, 1.5, 1.5), Color(0.72, 0.7, 0.66), 0.7)
	# ---- cielo: HDRI CC0 de Poly Haven (activos-epic) o procedural calido ----
	env = Environment.new()
	var sky := Sky.new()
	var hdri = load("res://texturas/cielo.hdr")
	if hdri:
		var pan := PanoramaSkyMaterial.new()
		pan.panorama = hdri
		pan.energy_multiplier = 0.8
		sky.sky_material = pan
		usando_hdri = true
	else:
		var psm := ProceduralSkyMaterial.new()
		cielo_mat = psm
		psm.sky_top_color = Color(0.35, 0.55, 0.85)
		psm.sky_horizon_color = Color(0.98, 0.85, 0.6)
		psm.ground_bottom_color = Color(0.55, 0.45, 0.3)
		psm.ground_horizon_color = Color(0.98, 0.85, 0.6)
		psm.sun_angle_max = 25.0
		sky.sky_material = psm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# neblina calida suave: da profundidad y apoya la distancia de dibujado
	env.fog_enabled = true
	env.fog_light_color = Color(0.93, 0.86, 0.72)
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.25
	env.fog_density = 0.0042
	env.fog_sky_affect = 0.15
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# sol bajo dorado, sombras largas
	sol = DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-38, -35, 0)
	sol.light_color = Color(1, 0.9, 0.74)
	sol.light_energy = 1.25
	sol.shadow_enabled = true
	add_child(sol)
	# terreno con PBR real: arena Megascans (color + normal)
	var terr := MeshInstance3D.new()
	terr.mesh = _malla_terreno()
	terr.material_override = _tex_mat("res://texturas/arena_color.jpg", "res://texturas/arena_normal.jpg", Vector3(30, 30, 30), Color(0.98, 0.94, 0.85), 0.55)
	add_child(terr)
	_colision_estatica(terr)
	# caminos de tierra marcados (sobre la arena, tono mas oscuro y pisado)
	var mat_camino := _tex_mat("res://texturas/arena_color.jpg", "res://texturas/arena_normal.jpg", Vector3(6, 1, 1), Color(0.62, 0.48, 0.3), 0.4)
	var camino := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(46, 4)
	camino.mesh = pm
	camino.position = Vector3(4, 0.06, 0)
	camino.material_override = mat_camino
	add_child(camino)
	var camino2 := MeshInstance3D.new()
	camino2.mesh = pm
	camino2.rotation.y = PI / 2.0
	camino2.scale = Vector3(0.6, 1, 1)
	camino2.position = Vector3(-6, 0.06, -6)
	camino2.material_override = mat_camino
	add_child(camino2)
	# mar de Galilea: shader de agua con oleaje, fresnel al cielo y agitacion
	agua = MeshInstance3D.new()
	var am := PlaneMesh.new()
	am.size = Vector2(50, 130)
	am.subdivide_width = 24
	am.subdivide_depth = 24
	agua.mesh = am
	agua.position = Vector3(58, 0.25, 0)
	agua_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = AGUA_SHADER
	agua_mat.shader = sh
	agua.material_override = agua_mat
	add_child(agua)
	# borde de orilla (ronda del Director): arena humeda oscura y satinada
	# pegada al agua + franja de espuma que respira (avanza y retrocede)
	var humeda := MeshInstance3D.new()
	var hm := PlaneMesh.new()
	hm.size = Vector2(2.6, 130)
	humeda.mesh = hm
	humeda.position = Vector3(32.2, 0.28, 0)
	var mh := StandardMaterial3D.new()
	mh.albedo_color = Color(0.5, 0.4, 0.24)
	mh.roughness = 0.32
	humeda.material_override = mh
	add_child(humeda)
	orilla = MeshInstance3D.new()
	var om := PlaneMesh.new()
	om.size = Vector2(1.5, 130)
	orilla.mesh = om
	orilla.position = Vector3(33.4, 0.32, 0)
	var mo := StandardMaterial3D.new()
	mo.albedo_color = Color(1, 0.99, 0.94, 0.5)
	mo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	orilla.material_override = mo
	add_child(orilla)
	# playa
	var playa := MeshInstance3D.new()
	var plm := PlaneMesh.new()
	plm.size = Vector2(10, 130)
	playa.mesh = plm
	playa.position = Vector3(29, 0.04, 0)
	playa.material_override = _tex_mat("res://texturas/arena_color.jpg", "res://texturas/arena_normal.jpg", Vector3(2, 24, 2), Color(1.05, 0.98, 0.82), 0.4)
	add_child(playa)
	# orilla lejana: franja de tierra al otro lado del lago
	var lejos := MeshInstance3D.new()
	var lm := PlaneMesh.new()
	lm.size = Vector2(14, 300)
	lejos.mesh = lm
	lejos.position = Vector3(92, 0.05, 0)
	lejos.material_override = _tex_mat("res://texturas/arena_color.jpg", "res://texturas/arena_normal.jpg", Vector3(3, 40, 3), Color(0.9, 0.84, 0.7), 0.4)
	add_child(lejos)
	# ---- anillo de montanas lejanas (siluetas tipo alturas del Golan) ----
	# con textura de roca PBR: la superficie se lee rocosa y no como dunas
	var mat_mont := _tex_mat("res://texturas/roca_color.jpg", "res://texturas/roca_normal.jpg", Vector3(4, 2.5, 4), Color(0.52, 0.48, 0.44), 0.5)
	var mat_mont2 := _tex_mat("res://texturas/roca_color.jpg", "res://texturas/roca_normal.jpg", Vector3(3, 2, 3), Color(0.44, 0.42, 0.4), 0.5)
	for i in 18:
		var ang := TAU * i / 18.0 + randf_range(-0.08, 0.08)
		var r := randf_range(125.0, 160.0)
		var mont := MeshInstance3D.new()
		var cm2 := CylinderMesh.new()
		cm2.top_radius = randf_range(1.0, 5.0)
		cm2.bottom_radius = randf_range(20.0, 34.0)
		cm2.height = randf_range(11.0, 24.0)
		cm2.radial_segments = 9
		mont.mesh = cm2
		mont.scale = Vector3(randf_range(1.2, 1.9), 1.0, 1.0)
		mont.position = Vector3(cos(ang) * r, cm2.height / 2.0 - 2.5, sin(ang) * r)
		mont.rotation.y = randf() * TAU
		mont.material_override = mat_mont if i % 2 == 0 else mat_mont2
		add_child(mont)
	# ---- aldea: CASAS DE MADERA tabla por tabla ----
	var casas := [Vector3(-10, 0, -10), Vector3(-16, 0, -4), Vector3(-4, 0, -14), Vector3(-14, 0, 8), Vector3(-6, 0, 12), Vector3(2, 0, -12), Vector3(6, 0, 10), Vector3(-20, 0, -12)]
	for c in casas:
		_casa(c)
	# arboles modelados: olivos y palmeras
	for i in 26:
		var x := randf_range(-26, 24)
		var z := randf_range(-28, 28)
		if absf(z) < 4 and x > -24 and x < 26:
			continue
		if x > 24:
			continue
		_arbol(Vector3(x, _altura(x, z), z), i % 3 == 0)
	# rocas 3D texturizadas (PBR ambientCG Rock023)
	for i in 18:
		var x := randf_range(-30, 30)
		var z := randf_range(-30, 30)
		if absf(z) < 3.5 and x > -24 and x < 28:
			continue
		var roca := MeshInstance3D.new()
		var rm := SphereMesh.new()
		rm.radius = 0.5
		rm.height = 1.0
		rm.radial_segments = 7
		rm.rings = 4
		roca.mesh = rm
		var s := randf_range(0.5, 2.2)
		roca.scale = Vector3(s, s * randf_range(0.5, 0.75), s * randf_range(0.7, 1.0))
		roca.position = Vector3(x, _altura(x, z) + 0.1, z)
		roca.rotation.y = randf() * TAU
		roca.material_override = mat_roca
		add_child(roca)
	_pasto()
	_polvo()
	# barca en la orilla (madera texturizada)
	var barca := Node3D.new()
	barca.position = Vector3(27, 0.35, 14)
	barca.rotation.y = 0.5
	var casco := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(4.5, 0.8, 1.8)
	casco.mesh = bm
	casco.material_override = mat_madera_osc
	barca.add_child(casco)
	var borde := MeshInstance3D.new()
	var b2 := BoxMesh.new()
	b2.size = Vector3(4.9, 0.25, 2.1)
	borde.mesh = b2
	borde.position.y = 0.45
	borde.material_override = mat_madera
	barca.add_child(borde)
	var mastil := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.top_radius = 0.06
	mm.bottom_radius = 0.08
	mm.height = 3.2
	mastil.mesh = mm
	mastil.position.y = 1.8
	mastil.material_override = mat_madera_osc
	barca.add_child(mastil)
	add_child(barca)
	_colision_caja(barca.global_position + Vector3(0, 0.5, 0), Vector3(4.5, 1, 2))

func _pasto() -> void:
	# matas de pasto instanciadas (MultiMesh) junto a la aldea y el lago;
	# se mecen en el shader. Sin cubrir el desierto: solo dos franjas.
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	# MATA de verdad (ronda del Director): 5 laminas finas ahusadas
	# cruzadas, casi punta arriba, como un mechon de hierba.
	var verts := PackedVector3Array()
	var uvs2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for giro in [0.0, PI / 5.0, 2.0 * PI / 5.0, 3.0 * PI / 5.0, 4.0 * PI / 5.0]:
		var base_i := verts.size()
		var dx := Vector3(cos(giro), 0, -sin(giro))
		# lamina fina y alta, con la punta inclinada (no un cono rigido)
		verts.append_array([-dx * 0.06 + Vector3(0, -0.31, 0), dx * 0.06 + Vector3(0, -0.31, 0), dx * 0.008 + Vector3(0.05, 0.31, 0), -dx * 0.008 + Vector3(0.05, 0.31, 0)])
		uvs2.append_array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
		idx.append_array([base_i, base_i + 1, base_i + 2, base_i, base_i + 2, base_i + 3])
	var arrs: Array = []
	arrs.resize(Mesh.ARRAY_MAX)
	arrs[Mesh.ARRAY_VERTEX] = verts
	arrs[Mesh.ARRAY_TEX_UV] = uvs2
	arrs[Mesh.ARRAY_INDEX] = idx
	var quad := ArrayMesh.new()
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs)
	var sh := Shader.new()
	sh.code = PASTO_SHADER
	var sm := ShaderMaterial.new()
	sm.shader = sh
	quad.surface_set_material(0, sm)
	mm.mesh = quad
	var puntos: Array = []
	for i in 700:
		var en_lago := i % 3 == 0
		var x := randf_range(22.0, 30.0) if en_lago else randf_range(-26.0, 12.0)
		var z := randf_range(-30.0, 30.0)
		if not en_lago and absf(z) < 3.0:
			continue
		if not en_lago and absf(z + 6.0) < 2.0 and x > -9.0 and x < -3.0:
			continue
		puntos.append(Vector3(x, _altura(x, z) + 0.31, z))
	mm.instance_count = puntos.size()
	for i in puntos.size():
		var bas := Basis(Vector3.UP, randf() * TAU)
		bas = bas * Basis(Vector3.RIGHT, randf_range(-0.14, 0.14))
		var t := Transform3D(bas.scaled(Vector3.ONE * randf_range(0.55, 1.0)), puntos[i])
		mm.set_instance_transform(i, t)
		# variacion de verde por mata (nada de un solo verde plano)
		mm.set_instance_color(i, Color().from_hsv(randf_range(0.2, 0.27), randf_range(0.3, 0.45), randf_range(0.55, 0.8)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)

func _polvo() -> void:
	# polvo flotando en el aire a la luz del sol (sobre la aldea)
	polvo_ambiente = GPUParticles3D.new()
	polvo_ambiente.amount = 110
	polvo_ambiente.lifetime = 9.0
	polvo_ambiente.position = Vector3(0, 2.5, 0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(30, 2.2, 30)
	pm.direction = Vector3(1, 0, 0.2)
	pm.spread = 40.0
	pm.initial_velocity_min = 0.08
	pm.initial_velocity_max = 0.3
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	polvo_ambiente.process_material = pm
	var esfera := SphereMesh.new()
	esfera.radius = 0.02
	esfera.height = 0.04
	esfera.radial_segments = 6
	esfera.rings = 3
	var mp := StandardMaterial3D.new()
	mp.albedo_color = Color(1, 0.95, 0.8, 0.4)
	mp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	esfera.material = mp
	polvo_ambiente.draw_pass_1 = esfera
	add_child(polvo_ambiente)
	# polvo al caminar: emisor a los pies de Jesus (se activa al moverse)
	polvo_pies = GPUParticles3D.new()
	polvo_pies.amount = 26
	polvo_pies.lifetime = 0.7
	polvo_pies.emitting = false
	polvo_pies.position = Vector3(0, 0.12, 0)
	var pm2 := ParticleProcessMaterial.new()
	pm2.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm2.emission_sphere_radius = 0.3
	pm2.direction = Vector3(0, 1, 0)
	pm2.spread = 55.0
	pm2.initial_velocity_min = 0.4
	pm2.initial_velocity_max = 1.0
	pm2.gravity = Vector3(0, 0.5, 0)
	pm2.scale_min = 1.0
	pm2.scale_max = 2.2
	polvo_pies.process_material = pm2
	var esfera2 := SphereMesh.new()
	esfera2.radius = 0.045
	esfera2.height = 0.09
	esfera2.radial_segments = 6
	esfera2.rings = 3
	var mp2 := StandardMaterial3D.new()
	mp2.albedo_color = Color(0.85, 0.72, 0.5, 0.35)
	mp2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mp2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	esfera2.material = mp2
	polvo_pies.draw_pass_1 = esfera2

func _altura(x: float, z: float) -> float:
	var d_aldea := clampf((Vector2(x, z).distance_to(Vector2(-8, 0)) - 18.0) / 20.0, 0.0, 1.0)
	var d_playa := clampf((26.0 - x) / 10.0, 0.0, 1.0)
	var h := (sin(x * 0.08) * cos(z * 0.07) * 1.6 + sin(x * 0.2 + z * 0.15) * 0.5) * d_aldea
	return h * minf(d_playa + 0.35, 1.0) if x < 24 else 0.0

func _malla_terreno() -> ArrayMesh:
	var res := 48
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in res + 1:
		for i in res + 1:
			var x := -60.0 + 120.0 * i / res
			var z := -60.0 + 120.0 * j / res
			var y := _altura(x, z) if x < 30 else -0.4
			verts.append(Vector3(x, y, z))
			norms.append(Vector3.UP)
			uvs.append(Vector2(i / float(res), j / float(res)))
	for j in res:
		for i in res:
			var a := j * (res + 1) + i
			var b := a + 1
			var c := a + res + 1
			var d := c + 1
			idx.append_array([a, c, b, b, c, d])
	var arrs: Array = []
	arrs.resize(Mesh.ARRAY_MAX)
	arrs[Mesh.ARRAY_VERTEX] = verts
	arrs[Mesh.ARRAY_NORMAL] = norms
	arrs[Mesh.ARRAY_TEX_UV] = uvs
	arrs[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs)
	return m

func _colision_estatica(mi: MeshInstance3D) -> void:
	var cuerpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var mundo := WorldBoundaryShape3D.new()
	forma.shape = mundo
	cuerpo.add_child(forma)
	add_child(cuerpo)

func _colision_caja(pos: Vector3, tam: Vector3) -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.position = pos
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tam
	forma.shape = caja
	cuerpo.add_child(forma)
	add_child(cuerpo)

func _tablon(padre: Node3D, tam: Vector3, pos: Vector3, mat: Material, rot_x := 0.0) -> void:
	var t := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	t.mesh = b
	t.position = pos
	t.rotation.x = rot_x
	t.material_override = mat
	padre.add_child(t)

func _casa(pos: Vector3) -> void:
	# CASA DE MADERA TABLA POR TABLA (orden de Darrin): paredes de tablones
	# horizontales individuales con textura WoodGrain 03 + mapa normal (la
	# veta tiene relieve), vigas de esquina oscuras, puerta de tablones
	# verticales con clavos, techo de tablones inclinados.
	var casa := Node3D.new()
	casa.position = Vector3(pos.x, _altura(pos.x, pos.z), pos.z)
	var n := 7
	var alto_t := 0.4
	for i in n:
		var y := 0.2 + i * alto_t
		var jit := 0.012 if i % 2 == 0 else -0.012
		# frente (con puerta encima) y fondo
		_tablon(casa, Vector3(4.0, alto_t - 0.03, 0.12), Vector3(0, y, 1.8 + jit), mat_madera)
		_tablon(casa, Vector3(4.0, alto_t - 0.03, 0.12), Vector3(0, y, -1.8 - jit), mat_madera)
		# laterales
		_tablon(casa, Vector3(0.12, alto_t - 0.03, 3.48), Vector3(2.0 + jit, y, 0), mat_madera)
		_tablon(casa, Vector3(0.12, alto_t - 0.03, 3.48), Vector3(-2.0 - jit, y, 0), mat_madera)
	# vigas de esquina + viga superior frontal/trasera
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_tablon(casa, Vector3(0.24, 2.95, 0.24), Vector3(2.0 * sx, 1.45, 1.8 * sz), mat_madera_osc)
		_tablon(casa, Vector3(4.3, 0.22, 0.2), Vector3(0, 2.9, 1.85 * sx), mat_madera_osc)
	# puerta de tablones verticales con travesanos y clavos
	var puerta := Node3D.new()
	puerta.position = Vector3(0.5, 0, 1.9)
	for i in 3:
		_tablon(puerta, Vector3(0.3, 1.75, 0.07), Vector3(-0.32 + i * 0.32, 0.88, 0), mat_madera_osc)
	_tablon(puerta, Vector3(1.0, 0.14, 0.04), Vector3(0, 1.5, 0.06), mat_madera)
	_tablon(puerta, Vector3(1.0, 0.14, 0.04), Vector3(0, 0.3, 0.06), mat_madera)
	var mat_clavo := _mat(Color(0.12, 0.1, 0.1), 0.6)
	for cx in [-0.32, 0.0, 0.32]:
		for cy in [1.5, 0.3]:
			var clavo := MeshInstance3D.new()
			var cm3 := CylinderMesh.new()
			cm3.top_radius = 0.022
			cm3.bottom_radius = 0.022
			cm3.height = 0.03
			clavo.mesh = cm3
			clavo.rotation.x = PI / 2.0
			clavo.position = Vector3(cx, cy, 0.09)
			clavo.material_override = mat_clavo
			puerta.add_child(clavo)
	casa.add_child(puerta)
	# techo: dos aguas de tablones + cumbrera
	_tablon(casa, Vector3(4.7, 0.1, 2.7), Vector3(0, 3.45, 1.08), mat_madera_osc, 0.52)
	_tablon(casa, Vector3(4.7, 0.1, 2.7), Vector3(0, 3.45, -1.08), mat_madera_osc, -0.52)
	_tablon(casa, Vector3(4.8, 0.16, 0.24), Vector3(0, 4.05, 0), mat_madera_osc)
	add_child(casa)
	_colision_caja(casa.position + Vector3(0, 1.4, 0), Vector3(4, 2.8, 3.6))

func _arbol(pos: Vector3, palmera: bool) -> void:
	var t := Node3D.new()
	t.position = pos
	var esc := randf_range(0.85, 1.25)
	t.scale = Vector3.ONE * esc
	if palmera:
		# tronco curvo por tramos + corona de hojas modeladas que caen
		var desp := Vector3.ZERO
		for k in 4:
			var tramo := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.11 - k * 0.012
			cm.bottom_radius = 0.15 - k * 0.012
			cm.height = 1.0
			tramo.mesh = cm
			desp += Vector3(0.09, 0.92, 0.02)
			tramo.position = desp
			tramo.rotation.z = -0.1
			tramo.material_override = mat_madera_osc
			t.add_child(tramo)
		for k in 7:
			var hoja := MeshInstance3D.new()
			var hm := BoxMesh.new()
			hm.size = Vector3(2.7, 0.05, 0.42)
			hoja.mesh = hm
			var ang := k * TAU / 7.0
			hoja.position = desp + Vector3(cos(ang) * 1.05, 0.55, sin(ang) * 1.05)
			hoja.rotation.y = -ang
			hoja.rotation.z = -0.5
			hoja.material_override = _mat(Color(0.24, 0.48, 0.2))
			t.add_child(hoja)
	else:
		# olivo: tronco retorcido en dos tramos + copa grisacea en 4 masas
		var tronco := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.16
		cm.bottom_radius = 0.3
		cm.height = 1.6
		tronco.mesh = cm
		tronco.position = Vector3(0, 0.8, 0)
		tronco.rotation.z = 0.14
		tronco.material_override = mat_madera_osc
		t.add_child(tronco)
		var rama := MeshInstance3D.new()
		var rm2 := CylinderMesh.new()
		rm2.top_radius = 0.09
		rm2.bottom_radius = 0.15
		rm2.height = 1.2
		rama.mesh = rm2
		rama.position = Vector3(0.35, 1.95, 0.1)
		rama.rotation.z = -0.5
		rama.material_override = mat_madera_osc
		t.add_child(rama)
		var mat_copa := _mat(Color(0.29, 0.37, 0.19))
		var mat_copa2 := _mat(Color(0.24, 0.32, 0.16))
		# copa ORGANICA (ronda del Director): racimo de 8 esferas facetadas
		# desplazadas con variacion, verde olivo oscuro — nada de elipsoide
		# liso tipo hongo.
		for k in 8:
			var copa := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = randf_range(0.42, 0.72)
			sm.height = sm.radius * 1.6
			sm.radial_segments = 7
			sm.rings = 4
			copa.mesh = sm
			var ang2 := k * 2.4
			var rr := 0.55 if k > 0 else 0.0
			copa.position = Vector3(0.3 + cos(ang2) * rr, 2.75 + randf_range(-0.15, 0.45), sin(ang2) * rr)
			copa.scale = Vector3(randf_range(1.0, 1.35), randf_range(0.6, 0.85), randf_range(1.0, 1.35))
			copa.rotation.y = randf() * TAU
			copa.material_override = mat_copa if k % 2 == 0 else mat_copa2
			t.add_child(copa)
	add_child(t)

# ---------------------------------------------------------------- personajes MPFB y poses procedurales
## Retarget Mixamo->MPFB intentado primero (ver PRODUCCION.md): la via que
## quedo es la coreografia procedural por codigo sobre el rig game_engine,
## patron de gestos procedurales de «James y la Roca».
const EJE_X := Vector3(1, 0, 0)
const EJE_Y := Vector3(0, 1, 0)
const EJE_Z := Vector3(0, 0, 1)
var FLEX := -1.0  # signo de flexion (cadera/rodilla/brazos hacia adelante)

func _buscar(n: Node, tipo: String) -> Node:
	if (tipo == "Skeleton3D" and n is Skeleton3D) or (tipo == "AnimationPlayer" and n is AnimationPlayer) or (tipo == "MeshInstance3D" and n is MeshInstance3D):
		return n
	for c in n.get_children():
		var r := _buscar(c, tipo)
		if r:
			return r
	return null

func _cargar_mpfb(ruta: String) -> Dictionary:
	var d := {"nodo": null, "skel": null, "rest": {}, "huesos": {}, "base_y": 0.0}
	var ps: PackedScene = load(ruta)
	if ps == null:
		return d
	var inst := ps.instantiate()
	d["nodo"] = inst
	# Las sandalias (mallas Cube sueltas pesadas al rig) se estiran como
	# tablas al rotar muslo/pie: se ocultan; el pie del cuerpo queda visible.
	_ocultar_sandalias(inst)
	var sk := _buscar(inst, "Skeleton3D") as Skeleton3D
	d["skel"] = sk
	if sk:
		for i in sk.get_bone_count():
			d["huesos"][sk.get_bone_name(i)] = i
			d["rest"][i] = sk.get_bone_rest(i)
	return d

func _ocultar_sandalias(n: Node) -> void:
	if n is MeshInstance3D and n.name.to_lower().contains("sandal"):
		(n as MeshInstance3D).visible = false
	for c in n.get_children():
		_ocultar_sandalias(c)

func _ocultar_pelo_lamina(n: Node) -> void:
	# El pelo long01 de MPFB se lee como LAMINA NEGRA RECTANGULAR desde
	# atras (ronda del Director): se oculta y se sustituye por pelo
	# procedural con volumen (ver _pelo_procedural).
	if n is MeshInstance3D and n.name.to_lower().contains("long01"):
		(n as MeshInstance3D).visible = false
	for c in n.get_children():
		_ocultar_pelo_lamina(c)

func _pieza_pelo(padre: Node, pos: Vector3, escala: Vector3, color: Color, rot_x := 0.0) -> void:
	var p := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.1
	sm.height = 0.2
	sm.radial_segments = 10
	sm.rings = 6
	p.mesh = sm
	p.position = pos
	p.scale = escala
	p.rotation.x = rot_x
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.92
	p.material_override = m
	padre.add_child(p)

func _pelo_procedural(d: Dictionary) -> void:
	# Pelo con volumen anclado al hueso head (BoneAttachment3D): casquete
	# que sigue la cabeza + caida trasera en dos capas redondeadas +
	# mechones laterales. Marron oscuro con variacion, nada de bloque plano.
	var sk := d["skel"] as Skeleton3D
	if sk == null:
		return
	_ocultar_pelo_lamina(d["nodo"] as Node)
	var att := BoneAttachment3D.new()
	att.bone_name = "head"
	sk.add_child(att)
	var c1 := Color(0.15, 0.09, 0.05)
	var c2 := Color(0.21, 0.13, 0.07)
	# casquete sobre el craneo
	_pieza_pelo(att, Vector3(0, 0.085, -0.005), Vector3(1.08, 0.95, 1.08), c1)
	# flequillo suave sobre la frente (+Z es el frente en este rig)
	_pieza_pelo(att, Vector3(0, 0.075, 0.055), Vector3(0.95, 0.6, 0.7), c2)
	# caida trasera: dos capas redondeadas que bajan por la nuca/espalda
	_pieza_pelo(att, Vector3(0, -0.13, -0.085), Vector3(1.0, 2.3, 0.55), c1, 0.12)
	_pieza_pelo(att, Vector3(0.02, -0.19, -0.1), Vector3(0.8, 1.8, 0.45), c2, 0.2)
	# mechones laterales sobre las orejas
	_pieza_pelo(att, Vector3(0.1, -0.03, 0.0), Vector3(0.38, 1.35, 0.62), c2)
	_pieza_pelo(att, Vector3(-0.1, -0.03, 0.0), Vector3(0.38, 1.35, 0.62), c1)

func _rot(d: Dictionary, nombre: String, eje: Vector3, ang: float) -> void:
	var sk := d["skel"] as Skeleton3D
	if sk == null:
		return
	var idx: int = d["huesos"].get(nombre, -1)
	if idx < 0:
		return
	var rest: Transform3D = d["rest"][idx]
	sk.set_bone_pose_rotation(idx, rest.basis.get_rotation_quaternion() * Quaternion(eje, ang))

func _reset_pose(d: Dictionary) -> void:
	var sk := d["skel"] as Skeleton3D
	if sk == null:
		return
	for i in sk.get_bone_count():
		sk.reset_bone_pose(i)
	var n := d["nodo"] as Node3D
	if n:
		n.position.y = d["base_y"]

func _pose_idle(d: Dictionary, t: float) -> void:
	_reset_pose(d)
	_rot(d, "spine_03", EJE_X, sin(t * 1.3) * 0.025)
	_rot(d, "head", EJE_Y, sin(t * 0.23) * 0.06)
	_rot(d, "upperarm_l", EJE_X, FLEX * 0.05 + sin(t * 1.3) * 0.015)
	_rot(d, "upperarm_r", EJE_X, FLEX * 0.05 + sin(t * 1.3 + 0.4) * 0.015)
	_rot(d, "lowerarm_l", EJE_X, FLEX * 0.18)
	_rot(d, "lowerarm_r", EJE_X, FLEX * 0.18)

func _pose_caminar(d: Dictionary, fase: float, amp := 1.0) -> void:
	_reset_pose(d)
	var s := sin(fase)
	var c := sin(fase + PI)
	_rot(d, "thigh_l", EJE_X, FLEX * s * 0.38 * amp)
	_rot(d, "thigh_r", EJE_X, FLEX * c * 0.38 * amp)
	_rot(d, "calf_l", EJE_X, FLEX * (0.05 + maxf(0.0, -sin(fase - 0.6)) * 0.5) * amp)
	_rot(d, "calf_r", EJE_X, FLEX * (0.05 + maxf(0.0, -sin(fase + PI - 0.6)) * 0.5) * amp)
	_rot(d, "foot_l", EJE_X, FLEX * c * 0.1 * amp)
	_rot(d, "foot_r", EJE_X, FLEX * s * 0.1 * amp)
	_rot(d, "upperarm_l", EJE_X, FLEX * c * 0.42 * amp)
	_rot(d, "upperarm_r", EJE_X, FLEX * s * 0.42 * amp)
	_rot(d, "lowerarm_l", EJE_X, FLEX * (0.22 + maxf(0.0, c) * 0.15) * amp)
	_rot(d, "lowerarm_r", EJE_X, FLEX * (0.22 + maxf(0.0, s) * 0.15) * amp)
	_rot(d, "spine_02", EJE_Z, sin(fase) * 0.045 * amp)
	_rot(d, "spine_03", EJE_Y, sin(fase) * 0.05 * amp)
	var n := d["nodo"] as Node3D
	if n:
		n.position.y = d["base_y"] + absf(cos(fase)) * 0.05 * amp

func _pose_sentado(d: Dictionary, cruzar := 0.0) -> void:
	# Sentado SIN rotar piernas: la tunica-torno llega a los tobillos y cubre
	# las piernas; rotar muslo/pantorrilla estiraba la tela en lanzas.
	# Se baja el nodo y se inclina el torso: se lee sentado en el suelo.
	_reset_pose(d)
	_rot(d, "spine_02", EJE_X, FLEX * 0.1)
	_rot(d, "spine_03", EJE_X, FLEX * 0.16)
	_rot(d, "upperarm_l", EJE_X, FLEX * 0.3)
	_rot(d, "upperarm_r", EJE_X, FLEX * 0.3)
	_rot(d, "lowerarm_l", EJE_X, FLEX * 0.35)
	_rot(d, "lowerarm_r", EJE_X, FLEX * 0.35)
	var n := d["nodo"] as Node3D
	if n:
		n.position.y = d["base_y"] - 0.42

func _pose_arrodillado(d: Dictionary) -> void:
	# Solo Bartimeo: arrodillado junto al camino (verificado en captura 04).
	_reset_pose(d)
	_rot(d, "thigh_l", EJE_X, FLEX * 1.15)
	_rot(d, "thigh_r", EJE_X, FLEX * 1.15)
	_rot(d, "calf_l", EJE_X, -FLEX * 2.15)
	_rot(d, "calf_r", EJE_X, -FLEX * 2.15)
	_rot(d, "spine_03", EJE_X, FLEX * 0.14)
	_rot(d, "upperarm_l", EJE_X, FLEX * 0.25)
	_rot(d, "upperarm_r", EJE_X, FLEX * 0.25)
	_rot(d, "lowerarm_l", EJE_X, FLEX * 0.3)
	_rot(d, "lowerarm_r", EJE_X, FLEX * 0.3)
	var n := d["nodo"] as Node3D
	if n:
		n.position.y = d["base_y"] - 0.5

func _pose_brazos_arriba(d: Dictionary, k: float) -> void:
	_rot(d, "upperarm_l", EJE_Z, -2.35 * k)
	_rot(d, "upperarm_r", EJE_Z, 2.35 * k)
	_rot(d, "upperarm_l", EJE_X, FLEX * 0.25 * k)
	_rot(d, "upperarm_r", EJE_X, FLEX * 0.25 * k)
	_rot(d, "lowerarm_l", EJE_X, FLEX * 0.25 * k)
	_rot(d, "lowerarm_r", EJE_X, FLEX * 0.25 * k)

func _pose_abrazo(d: Dictionary, k: float) -> void:
	_rot(d, "upperarm_l", EJE_X, FLEX * 1.15 * k)
	_rot(d, "upperarm_r", EJE_X, FLEX * 1.15 * k)
	_rot(d, "lowerarm_l", EJE_X, FLEX * 0.55 * k)
	_rot(d, "lowerarm_r", EJE_X, FLEX * 0.55 * k)
	_rot(d, "spine_03", EJE_X, FLEX * 0.1 * k)

func _figura_respaldo(color_tunica: Color, color_manto: Color, sentado := false) -> Node3D:
	# Solo respaldo si un GLB no cargara (no deberia pasar).
	var f := Node3D.new()
	var tunica := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.26
	cm.bottom_radius = 0.48
	cm.height = 1.25
	tunica.mesh = cm
	tunica.position.y = 0.62 if not sentado else 0.35
	tunica.material_override = _mat(color_tunica)
	f.add_child(tunica)
	var cabeza := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.21
	sm.height = 0.42
	cabeza.mesh = sm
	cabeza.position.y = 1.52 if not sentado else 1.05
	cabeza.material_override = _mat(Color(0.76, 0.57, 0.42))
	f.add_child(cabeza)
	return f

func _poner(d: Dictionary, padre: Node, pos: Vector3, rot_y := 0.0, escala := 1.0) -> Node3D:
	var n := d["nodo"] as Node3D
	if n == null:
		n = _figura_respaldo(Color(0.6, 0.5, 0.35), Color(0.4, 0.3, 0.2))
		d["nodo"] = n
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * escala
	d["base_y"] = pos.y
	padre.add_child(n)
	return n

func _construir_npcs() -> void:
	# Bartimeo MPFB: sentado junto al camino, a la entrada de la aldea
	bart = _cargar_mpfb("res://personajes-mpfb/bartimeo.glb")
	bartimeo = _poner(bart, self, Vector3(10, 0, 3.2), -1.2)
	_pose_arrodillado(bart)
	# discipulos junto a la barca (aldeano + anciano MPFB)
	disc = _cargar_mpfb("res://personajes-mpfb/aldeano.glb")
	discipulo = _poner(disc, self, Vector3(24.5, 0, 12), 2.4)
	disc2 = _cargar_mpfb("res://personajes-mpfb/anciano.glb")
	discipulo2 = _poner(disc2, self, Vector3(23.2, 0, 15.5), 2.9)
	# nino de los panes: aldeano a escala de nino
	nino = _cargar_mpfb("res://personajes-mpfb/aldeano.glb")
	nino_panes = _poner(nino, self, Vector3(20, 0, -8), 0.4, 0.62)
	# multitud junto al lago: MPFB con variantes (aldeano/aldeana/anciano)
	cestas_panes = Node3D.new()
	cestas_panes.position = Vector3(20, 0, -10)
	add_child(cestas_panes)
	var rutas := ["res://personajes-mpfb/aldeano.glb", "res://personajes-mpfb/aldeana.glb", "res://personajes-mpfb/anciano.glb"]
	for i in 14:
		var d := _cargar_mpfb(rutas[i % 3])
		var ang := TAU * i / 14.0
		var p := _poner(d, self, Vector3(20 + cos(ang) * randf_range(2.5, 5.5), 0, -10 + sin(ang) * randf_range(2.5, 5.0)), randf() * TAU, randf_range(0.94, 1.04))
		multitud.append(d)
		multitud_nodos.append(p)
	for i in 3:
		_cesta(cestas_panes, Vector3(cos(TAU * i / 3.0) * 1.2, 0, sin(TAU * i / 3.0) * 1.2), 2)
	panes_extra = Node3D.new()
	panes_extra.position = Vector3(20, 0, -10)
	panes_extra.visible = false
	add_child(panes_extra)
	for i in 5:
		_cesta(panes_extra, Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)), 7)
	# aldeanos que caminan / esperan (MPFB mixto)
	var rutas2 := ["res://personajes-mpfb/aldeano.glb", "res://personajes-mpfb/aldeana.glb", "res://personajes-mpfb/anciano.glb", "res://personajes-mpfb/aldeana.glb", "res://personajes-mpfb/aldeano.glb"]
	for i in 5:
		var d := _cargar_mpfb(rutas2[i])
		var a := _poner(d, self, Vector3(-14 + i * 5.0, 0, -3 + (i % 2) * 7), randf() * TAU)
		aldeanos.append({"d": d, "n": a, "origen": a.position, "fase": randf() * TAU, "camina": i % 2 == 0})

func _cesta(padre: Node3D, pos: Vector3, panes: int) -> void:
	var c := Node3D.new()
	c.position = pos
	var base := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.42
	cm.bottom_radius = 0.3
	cm.height = 0.3
	base.mesh = cm
	base.position.y = 0.15
	base.material_override = _mat(Color(0.6, 0.45, 0.22))
	c.add_child(base)
	for i in panes:
		var pan := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.2
		pan.mesh = sm
		pan.scale = Vector3(1.3, 0.6, 0.9)
		pan.position = Vector3(randf_range(-0.2, 0.2), 0.32 + (i / 3) * 0.1, randf_range(-0.2, 0.2))
		pan.material_override = _mat(Color(0.82, 0.62, 0.32))
		c.add_child(pan)
	padre.add_child(c)

# ---------------------------------------------------------------- jugador: Jesus MPFB
func _construir_jugador() -> void:
	player = Node3D.new()
	player.name = "Jesus"
	player.position = Vector3(14, 0, 0)
	add_child(player)
	pj = _cargar_mpfb("res://personajes-mpfb/jesus.glb")
	if pj["nodo"] != null:
		_poner(pj, player, Vector3.ZERO)
		_pelo_procedural(pj)  # ronda del Director: pelo con volumen
	else:
		var respaldo := _figura_respaldo(Color(0.92, 0.88, 0.75), Color(0.55, 0.2, 0.2))
		player.add_child(respaldo)
	# aura permanente
	aura = OmniLight3D.new()
	aura.position.y = 1.4
	aura.light_color = Color(1, 0.92, 0.7)
	aura.light_energy = 0.55
	aura.omni_range = 3.2
	player.add_child(aura)
	pulso = OmniLight3D.new()
	pulso.position.y = 1.2
	pulso.light_color = Color(1, 0.95, 0.75)
	pulso.light_energy = 0.0
	pulso.omni_range = 9.0
	player.add_child(pulso)
	anillo = MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.9
	toro.outer_radius = 1.0
	anillo.mesh = toro
	anillo.position.y = 0.25
	var am2 := StandardMaterial3D.new()
	am2.albedo_color = Color(1, 0.95, 0.7, 0.0)
	am2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	anillo.material_override = am2
	anillo.visible = false
	player.add_child(anillo)
	# polvo al caminar, a los pies
	if polvo_pies:
		player.add_child(polvo_pies)
	cam = Camera3D.new()
	cam.fov = 60.0
	add_child(cam)

# ---------------------------------------------------------------- nubes de texto
func say(personaje: Node3D, texto: String, duracion: float) -> void:
	_ocultar_bubble(personaje)
	var burbuja := Node3D.new()
	burbuja.name = "Bubble"
	burbuja.position = Vector3(0, 2.25, 0)
	var fondo := MeshInstance3D.new()
	var qm := QuadMesh.new()
	var ancho := clampf(0.6 + texto.length() * 0.078, 1.6, 4.4)
	qm.size = Vector2(ancho, 0.62 + (texto.length() / 38) * 0.28)
	fondo.mesh = qm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1, 1, 1, 0.95)
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	fondo.material_override = fm
	burbuja.add_child(fondo)
	var cola := MeshInstance3D.new()
	var cm3 := BoxMesh.new()
	cm3.size = Vector3(0.12, 0.22, 0.02)
	cola.mesh = cm3
	cola.position.y = -qm.size.y / 2.0 - 0.08
	var fm2 := StandardMaterial3D.new()
	fm2.albedo_color = Color(1, 1, 1, 0.95)
	fm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm2.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	cola.material_override = fm2
	burbuja.add_child(cola)
	var etiqueta := Label3D.new()
	etiqueta.text = texto
	etiqueta.font_size = 64
	etiqueta.pixel_size = 0.0033
	etiqueta.modulate = Color(0.12, 0.1, 0.08)
	etiqueta.outline_size = 6
	etiqueta.outline_modulate = Color(1, 1, 1)
	etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.width = 700.0
	etiqueta.position.z = 0.05
	etiqueta.render_priority = 10
	etiqueta.no_depth_test = false
	burbuja.add_child(etiqueta)
	personaje.add_child(burbuja)
	npc_bubbles[personaje] = {"nodo": burbuja, "resta": duracion}

func _ocultar_bubble(personaje: Node3D) -> void:
	var b := personaje.get_node_or_null("Bubble")
	if b:
		b.queue_free()
	npc_bubbles.erase(personaje)

# ---------------------------------------------------------------- UI
func _etiqueta_ui(texto: String, tam: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _construir_ui() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	hud_label = _etiqueta_ui("Milagros: 0/3", 26)
	hud_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_label.offset_top = 10
	hud_label.visible = false
	capa.add_child(hud_label)
	# menu inicial
	menu_panel = PanelContainer.new()
	menu_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sbm := StyleBoxFlat.new()
	sbm.bg_color = Color(0.08, 0.1, 0.18, 0.88)
	menu_panel.add_theme_stylebox_override("panel", sbm)
	capa.add_child(menu_panel)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_panel.add_child(vb)
	var t := _etiqueta_ui(TITULO, 52, Color(0.98, 0.9, 0.6))
	vb.add_child(t)
	var st := _etiqueta_ui(SUBTITULO, 24, Color(0.95, 0.92, 0.8))
	st.custom_minimum_size = Vector2(900, 0)
	vb.add_child(st)
	vb.add_child(_etiqueta_ui("Ayuda a quienes te necesitan", 26))
	var btn := Button.new()
	btn.text = "Comenzar"
	btn.custom_minimum_size = Vector2(260, 60)
	btn.add_theme_font_size_override("font_size", 28)
	btn.pressed.connect(_iniciar)
	var centro := CenterContainer.new()
	centro.add_child(btn)
	vb.add_child(centro)
	# tarjeta de versiculo
	tarjeta = PanelContainer.new()
	tarjeta.set_anchors_preset(Control.PRESET_CENTER)
	tarjeta.custom_minimum_size = Vector2(760, 320)
	tarjeta.position = Vector2(-380, -160)
	tarjeta.visible = false
	var sbt := StyleBoxFlat.new()
	sbt.bg_color = Color(0.97, 0.94, 0.84, 0.98)
	sbt.corner_radius_top_left = 18
	sbt.corner_radius_top_right = 18
	sbt.corner_radius_bottom_left = 18
	sbt.corner_radius_bottom_right = 18
	sbt.content_margin_left = 24
	sbt.content_margin_right = 24
	sbt.content_margin_top = 18
	sbt.content_margin_bottom = 18
	tarjeta.add_theme_stylebox_override("panel", sbt)
	capa.add_child(tarjeta)
	var tv := VBoxContainer.new()
	tarjeta.add_child(tv)
	tarjeta_texto = _etiqueta_ui("", 26, Color(0.15, 0.12, 0.08))
	tarjeta_texto.custom_minimum_size = Vector2(720, 170)
	tv.add_child(tarjeta_texto)
	tarjeta_cita = _etiqueta_ui("", 24, Color(0.45, 0.25, 0.1))
	tv.add_child(tarjeta_cita)
	tarjeta_btn = Button.new()
	tarjeta_btn.text = "Seguir"
	tarjeta_btn.pressed.connect(func() -> void: tarjeta.visible = false)
	tv.add_child(tarjeta_btn)
	# rotulo de cinematica (nombre del lugar / linea breve), abajo centrado
	cine_label = _etiqueta_ui("", 34, Color(0.98, 0.93, 0.75))
	cine_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	cine_label.offset_top = -110
	cine_label.offset_bottom = -60
	cine_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	cine_label.add_theme_constant_override("shadow_offset_x", 2)
	cine_label.add_theme_constant_override("shadow_offset_y", 2)
	cine_label.visible = false
	capa.add_child(cine_label)
	_construir_tactil(capa)

func _construir_tactil(capa: CanvasLayer) -> void:
	controles = CanvasLayer.new()
	controles.layer = 5
	add_child(controles)
	# --- joystick: base anclada abajo-izquierda, tamano segun viewport ---
	joy_base = Control.new()
	joy_base.name = "JoyBase"
	joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sbj := StyleBoxFlat.new()
	sbj.bg_color = Color(0, 0, 0, 0.35)
	sbj.corner_radius_top_left = 999
	sbj.corner_radius_top_right = 999
	sbj.corner_radius_bottom_left = 999
	sbj.corner_radius_bottom_right = 999
	sbj.border_color = Color(1, 1, 1, 0.7)
	sbj.set_border_width_all(3)
	panel.add_theme_stylebox_override("panel", sbj)
	joy_base.add_child(panel)
	joy_knob = Control.new()
	joy_knob.name = "JoyKnob"
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kp := Panel.new()
	kp.set_anchors_preset(Control.PRESET_FULL_RECT)
	kp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sbk := StyleBoxFlat.new()
	sbk.bg_color = Color(1, 1, 1, 0.55)
	sbk.corner_radius_top_left = 999
	sbk.corner_radius_top_right = 999
	sbk.corner_radius_bottom_left = 999
	sbk.corner_radius_bottom_right = 999
	kp.add_theme_stylebox_override("panel", sbk)
	joy_knob.add_child(kp)
	joy_base.add_child(joy_knob)
	controles.add_child(joy_base)
	# --- botones reales (reciben toque nativamente), anclados abajo-derecha ---
	btn_interact = Button.new()
	btn_interact.name = "BtnInteractuar"
	btn_interact.text = "✋ Interactuar"
	btn_interact.add_theme_font_size_override("font_size", 26)
	btn_interact.pressed.connect(func() -> void: interactuar())
	controles.add_child(btn_interact)
	btn_luz = Button.new()
	btn_luz.name = "BtnLuz"
	btn_luz.text = "✦ Luz"
	btn_luz.add_theme_font_size_override("font_size", 26)
	btn_luz.pressed.connect(func() -> void: _luz())
	controles.add_child(btn_luz)
	_reajustar_hud()
	get_viewport().size_changed.connect(_reajustar_hud)
	controles.visible = false

func _reajustar_hud() -> void:
	if joy_base == null or btn_interact == null:
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x <= 0.0:
		return
	var margen := clampf(vp.x * 0.03, 16.0, 48.0)
	# base del joystick: 20% del ancho de pantalla (minimo exigido 15%)
	var d := clampf(vp.x * 0.20, 150.0, 360.0)
	joy_base.set_anchors_preset(Control.PRESET_TOP_LEFT)
	joy_base.anchor_left = 0.0
	joy_base.anchor_top = 1.0
	joy_base.anchor_right = 0.0
	joy_base.anchor_bottom = 1.0
	joy_base.offset_left = margen
	joy_base.offset_top = -d - margen
	joy_base.offset_right = margen + d
	joy_base.offset_bottom = -margen
	var kd := d * 0.45
	joy_knob.anchor_left = 0.5
	joy_knob.anchor_top = 0.5
	joy_knob.anchor_right = 0.5
	joy_knob.anchor_bottom = 0.5
	joy_knob.offset_left = -kd / 2.0 + joy_vec.x * d * 0.27
	joy_knob.offset_top = -kd / 2.0 + joy_vec.y * d * 0.27
	joy_knob.offset_right = kd / 2.0 + joy_vec.x * d * 0.27
	joy_knob.offset_bottom = kd / 2.0 + joy_vec.y * d * 0.27
	# botones grandes apilados, anclados abajo-derecha
	var bw := clampf(vp.x * 0.19, 200.0, 300.0)
	var bh := clampf(vp.y * 0.11, 72.0, 110.0)
	btn_interact.anchor_left = 1.0
	btn_interact.anchor_top = 1.0
	btn_interact.anchor_right = 1.0
	btn_interact.anchor_bottom = 1.0
	btn_interact.offset_right = -margen
	btn_interact.offset_left = -margen - bw
	btn_interact.offset_bottom = -margen - bh - 14.0
	btn_interact.offset_top = -margen - bh * 2.0 - 14.0
	var bw2 := bw * 0.78
	btn_luz.anchor_left = 1.0
	btn_luz.anchor_top = 1.0
	btn_luz.anchor_right = 1.0
	btn_luz.anchor_bottom = 1.0
	btn_luz.offset_right = -margen
	btn_luz.offset_left = -margen - bw2
	btn_luz.offset_bottom = -margen
	btn_luz.offset_top = -margen - bh

func _actualizar_joy(pos_global: Vector2) -> void:
	var recto := joy_base.get_global_rect()
	var centro := recto.get_center()
	var v := (pos_global - centro) / (recto.size.x * 0.5)
	if v.length() > 1.0:
		v = v.normalized()
	joy_vec = v
	_reajustar_hud()

func _soltar_joy() -> void:
	joy_activo = false
	joy_touch_index = -1
	joy_mouse_activo = false
	joy_vec = Vector2.ZERO
	_reajustar_hud()

func _joy_en_punto(pos_global: Vector2) -> bool:
	return joy_base != null and joy_base.get_global_rect().grow(24.0).has_point(pos_global)

func _mostrar_menu() -> void:
	menu_panel.visible = true
	hud_label.visible = false

func _iniciar() -> void:
	if iniciado:
		menu_panel.visible = false
		return
	iniciado = true
	menu_panel.visible = false
	hud_label.visible = true
	controles.visible = true
	# cinematica de entrada a la aldea al comenzar (no bloquea el movimiento);
	# en modo captura no: cada captura prepara su propia escena
	if modo_capture == 0:
		_iniciar_cine_entrada("aldea")

func _mostrar_tarjeta(texto: String, cita: String, boton := "Seguir") -> void:
	tarjeta_texto.text = "«" + texto + "»"
	tarjeta_cita.text = cita
	tarjeta_btn.text = boton
	tarjeta.visible = true

func _construir_sonido() -> void:
	snd_milagro = _player_sonido("res://sonidos/milagro.wav")
	snd_viento = _player_sonido("res://sonidos/viento.wav")
	snd_calma = _player_sonido("res://sonidos/calma.wav")

func _player_sonido(ruta: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	if ResourceLoader.exists(ruta):
		p.stream = load(ruta)
	add_child(p)
	return p

# ---------------------------------------------------------------- cinematicas
func _iniciar_cine(tipo: String, dur: float, cam_ini: Vector3, cam_fin: Vector3, foco: Vector3, texto: String, lock: bool) -> void:
	cine = tipo
	cine_t = 0.0
	cine_dur = dur
	cine_cam_ini = cam_ini
	cine_cam_fin = cam_fin
	cine_foco = foco
	cine_lock = lock
	cine_bubble_hecha = false
	cine_label.text = texto
	cine_label.visible = texto != ""

func _iniciar_cine_entrada(zona: String) -> void:
	if modo_autotest or entradas_vistas.has(zona) or cine != "":
		return
	entradas_vistas[zona] = true
	var p := player.global_position
	match zona:
		"aldea":
			_iniciar_cine("entrada_aldea", 6.5, p + Vector3(10, 6.5, 12), p + Vector3(3.5, 2.6, 5.5), Vector3(-6, 1.2, 0), "Una aldea de Galilea", false)
		"orilla":
			_iniciar_cine("entrada_orilla", 6.0, p + Vector3(-9, 5.5, -10), p + Vector3(-4, 2.4, -4.5), Vector3(52, 0.6, 0), "El mar de Galilea", false)
		"bartimeo":
			_iniciar_cine("entrada_bartimeo", 5.5, bartimeo.global_position + Vector3(6, 3.4, 6), bartimeo.global_position + Vector3(3, 1.9, 3), bartimeo.global_position + Vector3(0, 1, 0), "Bartimeo, el ciego — Marcos 10", false)
		"panes":
			_iniciar_cine("entrada_panes", 5.5, nino_panes.global_position + Vector3(-7, 4, 7), nino_panes.global_position + Vector3(-3.4, 2, 3.4), Vector3(20, 0.8, -10), "La multitud junto al lago — Juan 6", false)
		"tempestad":
			_iniciar_cine("entrada_tempestad", 5.5, discipulo.global_position + Vector3(-6, 3.4, -6), discipulo.global_position + Vector3(-3, 1.9, -3), Vector3(27, 1, 14), "La barca en la orilla — Marcos 4", false)

func _iniciar_cine_alegria(id: String) -> void:
	var mid := player.global_position
	var dir := Vector3(sin(cam_yaw), 0, cos(cam_yaw))
	if id == "bartimeo":
		mid = (player.global_position + bartimeo.global_position) * 0.5
		_iniciar_cine("alegria_bartimeo", 10.0, mid + dir * 6.5 + Vector3(0, 2.6, 0), mid + dir * 4.0 + Vector3(0, 2.0, 0), mid + Vector3(0, 1.2, 0), "¡Veo! ¡Gloria a Dios!", true)
	elif id == "panes":
		mid = Vector3(20, 0, -10)
		_iniciar_cine("alegria_panes", 9.0, mid + Vector3(-8, 4.5, 8), mid + Vector3(-5, 2.8, 5), mid + Vector3(0, 0.8, 0), "Y comieron todos, y se saciaron", true)
	elif id == "tempestad":
		mid = (player.global_position + discipulo.global_position) * 0.5
		_iniciar_cine("alegria_tempestad", 9.0, mid + dir * 6.5 + Vector3(0, 2.6, 0), mid + dir * 4.2 + Vector3(0, 2.0, 0), mid + Vector3(0, 1.2, 0), "Y se hizo grande bonanza", true)

func _terminar_cine() -> void:
	if cine == "":
		return
	var era := cine
	cine = ""
	cine_lock = false
	cine_label.visible = false
	# estado final limpio de las poses de alegria
	if era == "alegria_bartimeo":
		_reset_pose(bart)
		_reset_pose(pj)
		bartimeo.position.y = bart["base_y"]
	if era == "alegria_panes":
		for d in multitud:
			_pose_sentado(d, 0.3)
		_reset_pose(nino)
	if era == "alegria_tempestad":
		_reset_pose(disc)
		_reset_pose(disc2)
	if not tarjeta_pendiente.is_empty():
		var tp: Array = tarjeta_pendiente
		tarjeta_pendiente = []
		_mostrar_tarjeta(tp[0], tp[1], tp[2])

func _actualizar_cine(delta: float) -> void:
	# en modo captura el tiempo de cine queda congelado en el valor preparado:
	# el fotograma es determinista aunque el Xvfb corra a pocos fps
	if modo_capture == 0:
		cine_t += delta
	var t := Time.get_ticks_msec() / 1000.0
	if cine == "alegria_bartimeo":
		player.look_at(bartimeo.global_position, Vector3.UP)
		if cine_t < 3.0:
			# salta de gozo con los brazos en alto
			_reset_pose(bart)
			_pose_brazos_arriba(bart, 1.0)
			bartimeo.position.y = bart["base_y"] + absf(sin(cine_t * 5.2)) * 0.38
		elif cine_t < 6.5:
			# se acerca y ABRAZA a Jesus (aproximacion procedural: avance +
			# brazos abiertos que se cierran; no existe clip de abrazo)
			var destino := player.global_position + (bartimeo.global_position - player.global_position).normalized() * 0.85
			destino.y = bart["base_y"]
			bartimeo.global_position = bartimeo.global_position.lerp(destino, clampf(delta * 2.2, 0.0, 1.0))
			bartimeo.look_at(player.global_position, Vector3.UP)
			bartimeo.position.y = bart["base_y"]
			var k := clampf((cine_t - 3.6) / 1.2, 0.0, 1.0)
			_reset_pose(bart)
			_pose_abrazo(bart, k)
			_reset_pose(pj)
			_pose_abrazo(pj, k * 0.8)
		else:
			_reset_pose(bart)
			_pose_idle(bart, t)
			_reset_pose(pj)
			_pose_idle(pj, t)
	elif cine == "alegria_panes":
		for i in multitud.size():
			var d: Dictionary = multitud[i]
			_pose_sentado(d, 0.3)
			_rot(d, "spine_02", EJE_X, FLEX * absf(sin(cine_t * 4.0 + i * 1.3)) * 0.12)
			if i % 3 == 0:
				_pose_brazos_arriba(d, 0.85)
		_reset_pose(nino)
		_pose_brazos_arriba(nino, 1.0)
		(nino["nodo"] as Node3D).position.y = nino["base_y"] + absf(sin(cine_t * 5.0)) * 0.16
	elif cine == "alegria_tempestad":
		if cine_t < 3.0:
			_reset_pose(disc)
			_pose_brazos_arriba(disc, 1.0)
			_reset_pose(disc2)
			_pose_brazos_arriba(disc2, 0.9)
		else:
			_pose_idle(disc, t)
			_pose_idle(disc2, t + 1.0)
			if not cine_bubble_hecha and cine_t >= 3.5:
				cine_bubble_hecha = true
				say(discipulo, TXT_MC441, 45.0 if modo_capture > 0 else 4.5)
	if cine_t >= cine_dur:
		_terminar_cine()

# ---------------------------------------------------------------- interaccion y milagros
func interactuar() -> void:
	if cine != "":
		if cine_lock:
			_terminar_cine()
			return
		# cinematica de entrada: el boton de accion la salta y la accion sigue
		_terminar_cine()
	if seq != "" or not iniciado:
		return
	if player.global_position.distance_to(bartimeo.global_position) < 5.0 and not hecho["bartimeo"]:
		_iniciar_secuencia("bartimeo")
	elif player.global_position.distance_to(nino_panes.global_position) < 7.0 and not hecho["panes"]:
		_iniciar_secuencia("panes")
	elif player.global_position.distance_to(discipulo.global_position) < 6.0 and not hecho["tempestad"]:
		_iniciar_secuencia("tempestad")

func _iniciar_secuencia(id: String) -> void:
	seq = id
	seq_t = 0.0
	if id == "bartimeo":
		say(player, "Vete, tu fe te ha salvado", 3.5)
		snd_milagro.play()
	elif id == "panes":
		say(player, "Dadles vosotros de comer — traed los panes", 3.0)
		snd_milagro.play()
	elif id == "tempestad":
		tormenta = true
		snd_viento.play()
		_aplicar_tormenta(true)

func _completar_milagro(id: String) -> void:
	if hecho[id]:
		return
	hecho[id] = true
	milagros += 1
	hud_label.text = "Milagros: %d/3" % milagros
	_luz()
	var texto := ""
	var cita := ""
	if id == "bartimeo":
		bartimeo_sentado = false
		_reset_pose(bart)  # SE LEVANTA: vuelve la pose de pie del rig MPFB
		bartimeo.position.y = bart["base_y"]
		bartimeo_follow = 14.0
		say(bartimeo, "¡Veo! ¡Gloria a Dios!", 4.0)
		texto = TXT_MC1052
		cita = "Marcos 10:52 (RVR1960)"
	elif id == "panes":
		panes_extra.visible = true
		for d in multitud:
			_pose_sentado(d, 0.3)  # la multitud se sienta en grupos a comer
		say(nino_panes, "¡Alcanzó para todos!", 4.0)
		texto = TXT_JN611
		cita = "Juan 6:11 (RVR1960)"
	elif id == "tempestad":
		tormenta = false
		_aplicar_tormenta(false)
		snd_calma.play()
		say(player, "Calla, enmudece", 3.0)
		texto = TXT_MC439
		cita = "Marcos 4:39 (RVR1960)"
	if milagros >= 3:
		texto = TXT_JN2031
		cita = "Juan 20:31 (RVR1960)"
	var boton := "Amén" if milagros >= 3 else "Seguir"
	if modo_autotest or modo_capture > 0:
		_mostrar_tarjeta(texto, cita, boton)
	else:
		# primero la cinematica de alegria; la tarjeta llega al terminar
		tarjeta_pendiente = [texto, cita, boton]
		_iniciar_cine_alegria(id)

func _aplicar_tormenta(activa: bool) -> void:
	if activa:
		if cielo_mat:
			cielo_mat.sky_top_color = Color(0.08, 0.1, 0.18)
			cielo_mat.sky_horizon_color = Color(0.3, 0.32, 0.38)
			cielo_mat.ground_horizon_color = Color(0.3, 0.3, 0.3)
		env.background_energy_multiplier = 0.32
		env.ambient_light_energy = 0.3
		env.fog_density = 0.016
		env.fog_light_color = Color(0.35, 0.38, 0.45)
		sol.light_energy = 0.35
		sol.light_color = Color(0.7, 0.75, 0.85)
		agua_mat.set_shader_parameter("color_profundo", Color(0.02, 0.1, 0.24, 0.97))
		agua_mat.set_shader_parameter("color_cielo", Color(0.3, 0.35, 0.45, 1.0))
		agua_mat.set_shader_parameter("agitacion", 1.0)
	else:
		if cielo_mat:
			cielo_mat.sky_top_color = Color(0.35, 0.55, 0.85)
			cielo_mat.sky_horizon_color = Color(0.98, 0.85, 0.6)
			cielo_mat.ground_horizon_color = Color(0.98, 0.85, 0.6)
		env.background_energy_multiplier = 1.0
		env.ambient_light_energy = 0.5
		env.fog_density = 0.0042
		env.fog_light_color = Color(0.93, 0.86, 0.72)
		sol.light_energy = 1.25
		sol.light_color = Color(1, 0.9, 0.74)
		agua_mat.set_shader_parameter("color_profundo", Color(0.05, 0.22, 0.42, 0.93))
		agua_mat.set_shader_parameter("color_cielo", Color(0.55, 0.75, 0.95, 1.0))
		agua_mat.set_shader_parameter("agitacion", 0.12)

func _luz() -> void:
	pulso_t = 0.0
	anillo.visible = true

# ---------------------------------------------------------------- autotest y capturas
func _autotest() -> void:
	var ok := true
	player.position = bartimeo.global_position + Vector3(1.5, 0, 1.5)
	interactuar()
	_completar_milagro("bartimeo")
	player.position = nino_panes.global_position + Vector3(1.5, 0, 1.5)
	interactuar()
	_completar_milagro("panes")
	player.position = discipulo.global_position + Vector3(1.5, 0, 1.5)
	interactuar()
	_completar_milagro("tempestad")
	if milagros != 3:
		ok = false
	if not tarjeta.visible:
		ok = false
	if tarjeta_texto.text.find("estas se han escrito") == -1:
		ok = false
		print("AUTOTEST_TEXTO_FINAL: ", tarjeta_texto.text)
	print("AUTOTEST_", "PASS" if ok else "FAIL", " milagros=", milagros, " tarjeta_final=", tarjeta.visible)

func _preparar_captura(n: int) -> void:
	forzar_tactil = true
	controles.visible = true
	match n:
		1:
			menu_panel.visible = true
			iniciado = false
			hud_label.visible = false
			controles.visible = false
		2:
			cam_yaw = 0.8
		3:
			player.position = Vector3(2, 0, 2)
		4:
			bartimeo.position = Vector3(16, 0, 1.0)
			bart["base_y"] = 0.0
			_pose_arrodillado(bart)
			player.position = bartimeo.global_position + Vector3(2.2, 0, 2.2)
			player.look_at(bartimeo.global_position, Vector3.UP)
			say(bartimeo, "¡Jesús, Hijo de David, ten misericordia de mí!", 30.0)
		5:
			_completar_milagro("bartimeo")
			tarjeta.visible = false
			player.position = bartimeo.global_position + Vector3(2.2, 0, 2.2)
		6:
			player.position = Vector3(20, 0, -3)
		7:
			_completar_milagro("panes")
			tarjeta.visible = false
			player.position = Vector3(20, 0, -3)
		8:
			tormenta = true
			_aplicar_tormenta(true)
			say(discipulo, "Maestro, ¿no tienes cuidado que perecemos?", 30.0)
			player.position = discipulo.global_position + Vector3(2.5, 0, 2.5)
		9:
			_aplicar_tormenta(false)
			player.position = discipulo.global_position + Vector3(2.5, 0, 2.5)
		10:
			pass # solo controles tactiles visibles
		11:
			_mostrar_tarjeta(TXT_MC1052, "Marcos 10:52 (RVR1960)")
		12:
			_completar_milagro("bartimeo")
			_completar_milagro("panes")
			_completar_milagro("tempestad")
		13, 14:
			player.position = Vector3(2, 0, 2)
			player.rotation.y = 0.0
		15:
			player.position = Vector3(30, 0, -6)  # panoramica del lago
		16:
			player.position = Vector3(-10, 0, -4.6)  # casa de madera de cerca
		17:
			entradas_vistas.clear()
			_iniciar_cine_entrada("aldea")
			cine_t = 2.8
		18:
			player.position = bartimeo.global_position + Vector3(2.4, 0, 2.4)
			_completar_milagro("bartimeo")
			tarjeta.visible = false
			_iniciar_cine_alegria("bartimeo")
			cine_t = 4.9  # fase del abrazo
		19:
			player.position = Vector3(17, 0, -5)
			_completar_milagro("panes")
			tarjeta.visible = false
			_iniciar_cine_alegria("panes")
			cine_t = 3.2
		20:
			cam_yaw = -2.2  # camara de cine desde tierra, no sobre la barca
			player.position = discipulo.global_position + Vector3(-3.2, 0, -1.2)
			_completar_milagro("tempestad")
			tarjeta.visible = false
			_iniciar_cine_alegria("tempestad")
			cine_t = 4.4  # ya salio la nube de Marcos 4:41
		21:
			player.position = Vector3(2, 0, 2)
			player.rotation.y = 0.6
		23:
			# diagnostico: caminata de perfil, cuerpo entero
			player.position = Vector3(14, 0, -6)
			player.rotation.y = 1.57

func _guardar_captura() -> void:
	var nombres := {1: "01_menu_inicial.png", 2: "02_mundo_aldea_mar.png", 3: "03_jesus_tercera_persona.png", 4: "04_bartimeo_nube.png", 5: "05_bartimeo_sanado.png", 6: "06_panes_antes.png", 7: "06_panes_despues.png", 8: "07_tempestad_durante.png", 9: "07_tempestad_calmada.png", 10: "08_controles_tactiles.png", 11: "09_tarjeta_versiculo.png", 12: "10_tarjeta_final.png", 13: "03a_jesus_frente.png", 14: "03b_jesus_espalda.png", 15: "15_panoramica_lago.png", 16: "16_casa_madera_cerca.png", 17: "17_cine_entrada_aldea.png", 18: "18_cine_abrazo_bartimeo.png", 19: "19_cine_panes.png", 20: "20_cine_tempestad.png", 21: "21_jesus_caminando.png", 23: "23_diag_caminata.png"}
	var img := get_viewport().get_texture().get_image()
	var ruta := "res://capturas/" + String(nombres.get(modo_capture, "captura.png"))
	img.save_png(ruta)
	print("CAPTURA_OK ", ruta, " ", img.get_size())

# ---------------------------------------------------------------- proceso
func _input(evento: InputEvent) -> void:
	# --- joystick virtual: toque real (ScreenTouch/ScreenDrag) y raton ---
	if iniciado and joy_base != null:
		if evento is InputEventScreenTouch:
			var t := evento as InputEventScreenTouch
			if t.pressed and _joy_en_punto(t.position):
				joy_activo = true
				joy_touch_index = t.index
				_actualizar_joy(t.position)
				get_viewport().set_input_as_handled()
			elif not t.pressed and t.index == joy_touch_index:
				_soltar_joy()
		elif evento is InputEventScreenDrag:
			var dr := evento as InputEventScreenDrag
			if joy_activo and dr.index == joy_touch_index:
				_actualizar_joy(dr.position)
				get_viewport().set_input_as_handled()
		elif evento is InputEventMouseButton:
			var mb := evento as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed and _joy_en_punto(mb.position):
					joy_mouse_activo = true
					joy_activo = true
					_actualizar_joy(mb.position)
					get_viewport().set_input_as_handled()
				elif not mb.pressed and joy_mouse_activo:
					_soltar_joy()
		elif evento is InputEventMouseMotion and joy_mouse_activo:
			_actualizar_joy((evento as InputEventMouseMotion).position)
	if evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cam_yaw -= (evento as InputEventMouseMotion).relative.x * 0.005
		cam_pitch = clampf(cam_pitch - (evento as InputEventMouseMotion).relative.y * 0.005, -1.0, 0.4)
	if evento.is_action_pressed("interact"):
		interactuar()
	if evento.is_action_pressed("luz"):
		if cine != "" and cine_lock:
			_terminar_cine()
		else:
			_luz()
	if evento is InputEventMouseButton and (evento as InputEventMouseButton).pressed and iniciado and modo_capture == 0:
		var mp := (evento as InputEventMouseButton).position
		var en_hud := _joy_en_punto(mp) or (btn_interact != null and btn_interact.get_global_rect().has_point(mp)) or (btn_luz != null and btn_luz.get_global_rect().has_point(mp))
		if not en_hud:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if evento.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
	frames += 1
	var tiempo := Time.get_ticks_msec() / 1000.0
	# cinematicas
	if cine != "":
		_actualizar_cine(delta)
	# secuencias temporizadas
	if seq != "":
		seq_t += delta
		var dur := 8.0 if seq == "tempestad" else 2.2
		if seq == "tempestad" and seq_t > 1.0 and seq_t < 1.2:
			say(discipulo, "Maestro, ¿no tienes cuidado que perecemos?", 3.0)
		if seq_t >= dur:
			var id := seq
			seq = ""
			_completar_milagro(id)
	# nubes: cuenta atras
	for p in npc_bubbles.keys():
		npc_bubbles[p]["resta"] = float(npc_bubbles[p]["resta"]) - delta
		if float(npc_bubbles[p]["resta"]) <= 0.0:
			_ocultar_bubble(p)
	# movimiento del jugador (las cinematicas de alegria SI bloquean; las de
	# entrada solo toman la camara, el jugador puede seguir caminando)
	var bloqueado := cine != "" and cine_lock
	if iniciado and modo_capture == 0 and not modo_autotest and not bloqueado:
		var entrada := Vector2.ZERO
		entrada.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
		entrada.y = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
		if joy_vec.length() > 0.15:
			entrada = joy_vec
		var vel := 7.5 if Input.is_key_pressed(KEY_SHIFT) else 4.2
		player_moviendose = entrada.length() > 0.1
		if player_moviendose:
			var dir := (Vector3(entrada.x, 0, entrada.y).rotated(Vector3.UP, cam_yaw))
			player.position += dir * vel * delta
			player.rotation.y = lerp_angle(player.rotation.y, atan2(dir.x, dir.z), 0.18)
			fase_caminata += delta * vel * 1.85
			if cine == "":
				_pose_caminar(pj, fase_caminata)
		else:
			if cine == "":
				_pose_idle(pj, tiempo)
		player.position.x = clampf(player.position.x, -34, 31)
		player.position.z = clampf(player.position.z, -34, 34)
		player.position.y = _altura(player.position.x, player.position.z) if player.position.x < 24 else 0.0
	else:
		player_moviendose = false
	if polvo_pies:
		polvo_pies.emitting = player_moviendose
	# bartimeo sigue a Jesus unos pasos (con caminata procedural)
	if bartimeo_follow > 0.0 and is_instance_valid(bartimeo) and cine == "":
		bartimeo_follow -= delta
		var d := player.global_position - bartimeo.global_position
		d.y = 0
		if d.length() > 1.6:
			bartimeo.global_position += d.normalized() * 2.4 * delta
			bartimeo.rotation.y = atan2(d.x, d.z)
			fase_bartimeo += delta * 6.4
			_pose_caminar(bart, fase_bartimeo, 0.85)
		else:
			_pose_idle(bart, tiempo)
	# aldeanos: unos caminan (con pose de caminata), otros esperan en idle
	for a in aldeanos:
		var dd: Dictionary = a["d"]
		if a["camina"]:
			var n := a["n"] as Node3D
			var f := tiempo + float(a["fase"])
			n.position.x = (a["origen"] as Vector3).x + sin(f * 0.25) * 3.0
			var nuevo_rot := 1.57 if cos(f * 0.25) > 0 else -1.57
			if absf(n.rotation.y - nuevo_rot) > 0.1:
				n.rotation.y = nuevo_rot
			_pose_caminar(dd, f * 5.2, 0.7)
		else:
			_pose_idle(dd, tiempo + float(a["fase"]))
	# NPC principales en idle cuando no pasa nada mas
	if cine == "" and seq == "":
		if not hecho["tempestad"]:
			_pose_idle(disc, tiempo + 0.7)
			_pose_idle(disc2, tiempo + 1.9)
		if not hecho["panes"]:
			_pose_idle(nino, tiempo + 0.3)
		if not hecho["bartimeo"] and bartimeo_sentado:
			pass # Bartimeo conserva su pose de sentado
	# cinematicas de entrada por proximidad (primera vez en cada zona)
	if iniciado and modo_capture == 0 and not modo_autotest and cine == "" and seq == "":
		if player.global_position.x > 22.0:
			_iniciar_cine_entrada("orilla")
		elif player.global_position.distance_to(bartimeo.global_position) < 6.5 and not hecho["bartimeo"]:
			_iniciar_cine_entrada("bartimeo")
		elif player.global_position.distance_to(nino_panes.global_position) < 8.0 and not hecho["panes"]:
			_iniciar_cine_entrada("panes")
		elif player.global_position.distance_to(discipulo.global_position) < 8.0 and not hecho["tempestad"]:
			_iniciar_cine_entrada("tempestad")
	# proximidad: necesidades en nube
	if iniciado and seq == "" and cine == "":
		if not hecho["bartimeo"] and player.global_position.distance_to(bartimeo.global_position) < 6.0 and not npc_bubbles.has(bartimeo):
			say(bartimeo, "¡Jesús, Hijo de David, ten misericordia de mí!", 4.0)
		if not hecho["panes"] and player.global_position.distance_to(nino_panes.global_position) < 7.0 and not npc_bubbles.has(nino_panes):
			say(nino_panes, "La gente tiene hambre", 4.0)
		if not hecho["tempestad"] and player.global_position.distance_to(discipulo.global_position) < 6.0 and not npc_bubbles.has(discipulo):
			say(discipulo, "Maestro, ¿no tienes cuidado que perecemos?", 4.0)
	# pulso de luz
	if pulso_t >= 0.0:
		pulso_t += delta
		var k := pulso_t / 1.4
		if k >= 1.0:
			pulso_t = -1.0
			pulso.light_energy = 0.0
			anillo.visible = false
		else:
			pulso.light_energy = 2.5 * (1.0 - k)
			anillo.scale = Vector3.ONE * (1.0 + k * 6.0)
			var m := anillo.material_override as StandardMaterial3D
			m.albedo_color.a = 0.55 * (1.0 - k)
	aura.light_energy = 0.5 + 0.12 * sin(Time.get_ticks_msec() / 300.0)
	# espuma de la orilla: respira (avanza/retrocede y pulsa su alpha)
	if orilla:
		(orilla.material_override as StandardMaterial3D).albedo_color.a = 0.38 + 0.2 * sin(tiempo * (2.2 if tormenta else 0.8))
		orilla.position.x = 33.4 + sin(tiempo * (1.4 if tormenta else 0.55)) * 0.3
	# camara
	var foco := player.global_position + Vector3(0, 1.6, 0)
	if cine != "":
		var kk := clampf(cine_t / maxf(cine_dur, 0.01), 0.0, 1.0)
		var ease := kk * kk * (3.0 - 2.0 * kk)
		cam.global_position = cine_cam_ini.lerp(cine_cam_fin, ease)
		cam.look_at(cine_foco, Vector3.UP)
	elif modo_capture == 1:
		cam.global_position = Vector3(18, 3, 10)
		cam.look_at(Vector3(0, 1, 0), Vector3.UP)
	elif modo_capture == 2:
		cam.global_position = Vector3(30, 16, 30)
		cam.look_at(Vector3(-4, 0, 0), Vector3.UP)
	elif modo_capture in [13, 14]:
		# MPFB mira hacia +Z: el frente se captura desde +Z
		var lado := 1.0 if modo_capture == 13 else -1.0
		cam.global_position = player.global_position + Vector3(0.7 * lado, 1.55, 3.1 * lado)
		cam.look_at(player.global_position + Vector3(0, 1.25, 0), Vector3.UP)
	elif modo_capture == 15:
		cam.global_position = Vector3(29, 3.4, -12)
		cam.look_at(Vector3(85, 0.5, 4), Vector3.UP)
	elif modo_capture == 16:
		cam.global_position = Vector3(-6.4, 1.7, -4.2)
		cam.look_at(Vector3(-10.5, 1.6, -8.6), Vector3.UP)
	elif modo_capture == 21:
		_pose_caminar(pj, 0.9)
		cam.global_position = player.global_position + Vector3(3.4, 1.4, 1.6)
		cam.look_at(player.global_position + Vector3(0, 1.0, 0), Vector3.UP)
	elif modo_capture == 23:
		_pose_caminar(pj, 0.9)
		cam.global_position = player.global_position + Vector3(0, 1.1, 3.4)
		cam.look_at(player.global_position + Vector3(0, 0.9, 0), Vector3.UP)
	elif modo_capture > 0:
		var atras := Vector3(sin(cam_yaw), 0, cos(cam_yaw)) * 5.2
		cam.global_position = foco + atras + Vector3(0, 2.4, 0)
		cam.look_at(foco, Vector3.UP)
	else:
		var dist := 5.2
		var offset := Vector3(sin(cam_yaw) * cos(cam_pitch), -sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * dist
		cam.global_position = foco + offset + Vector3(0, 0.6, 0)
		cam.look_at(foco, Vector3.UP)
	# salidas de verificacion
	if modo_autotest and frames > 20:
		get_tree().quit()
	if modo_capture > 0 and frames == 45:
		_guardar_captura()
	if modo_capture > 0 and frames > 55:
		get_tree().quit()
