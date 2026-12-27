Actúas como revisor senior de código GDScript (Godot 4.7.2). Este es FOBIA, un juego de terror en primera persona en un tren. Las fases 11 y 12 de su batería de pruebas NUNCA se han ejecutado (la batería siempre murió antes): la fase 11 recorre los vagones 2-6 resolviendo cada acertijo de botones en el orden del cartel, abre las 5 puertas, recoge mejoras (liga reforzada en vagón 3, horquilla de acero en vagón 4), acciona la PALANCA DE FRENO en la cabina y exige el estado FINAL; la fase 12 mata al jugador (salud a 1 + una rata) y exige el BUCLE: despertar en el vagón 1, piedras restauradas a 5, conocimiento de carteles CONSERVADO y puertas cerradas de nuevo. CAZA DEFECTOS en estas rutas antes de que la batería llegue: estados que no se reinician, señales no emitidas, contadores que se quedan, esperas (await) que pueden colgarse si el jugador muere a mitad, la palanca exigible sin requisitos, el bucle que no restaura algo, mejoras que no se reaplican tras morir, etc. Para cada hallazgo: archivo/función, mecanismo exacto del fallo, y la prueba mínima que lo expondría. Si una ruta está bien, dilo en una línea. Responde en español, técnico, sin rodeos. CÓDIGO COMPLETO:

===== scripts/juego.gd =====
extends Node3D
## FOBIA — raíz del juego. Construye el tren entero por código (6 vagones
## viejos y descuidados), lleva el estado (logo → menú → despertar →
## juego → fin), el bucle, el apagón de los 2 minutos, las paradas con
## ratas, el maletín, el narrador y la calidad real de la casa.

const Calidad := preload("res://scripts/calidad.gd")
const JugadorScript := preload("res://scripts/jugador.gd")
const HudScript := preload("res://scripts/hud.gd")
const MaletinScript := preload("res://scripts/maletin.gd")
const PiedraScript := preload("res://scripts/piedra.gd")
const RataScript := preload("res://scripts/rata.gd")

const PASO := 13.2           # distancia entre inicios de vagón
const LARGO := 12.0          # largo interior de cada vagón
const N_VAGONES := 6
const SECUENCIAS := [[1, 0, 2, 3, 4], [3, 1, 4, 2, 0], [2, 4, 1, 0, 3],
		[4, 3, 0, 1, 2], [0, 2, 3, 4, 1], [3, 4, 1, 2, 0]]
const NOMBRES_SIM := ["TRIÁNGULO", "CÍRCULO", "CUADRADO", "ESTRELLA", "CRUZ"]
const LORE := [
	"23:47 — El tren salió de la terminal. Nadie recuerda haber subido.",
	"El conductor murió con la mano en la palanca. El tren siguió solo.",
	"Sellaron los vagones por dentro. Las ratas heredaron los pasillos.",
	"La luz se apaga porque algo se alimenta de ella.",
	"Cinco puertas, cinco verdades. La última está en la cabina.",
	"Tira del freno solo cuando sepas toda la verdad.",
]
const LINEAS_NARRADOR := {
	"despertar": "Despiertas en un tren que no conoces... y que nunca se detiene.",
	"cartel": "Los carteles guardan la verdad de este tren. Léelos: el orden es la llave.",
	"puerta": "Una puerta menos. El último vagón guarda la respuesta.",
	"apagon": "La luz murió otra vez. Tu teléfono apenas respira: dos por ciento.",
	"ratas": "Cuando el tren se detiene... ellas suben. Defiéndete.",
	"bucle": "El bucle te devuelve al asiento. Pero lo que aprendiste, nadie te lo quita.",
	"cabina": "La cabina. El freno espera la verdad completa.",
	"final": "El tren se detuvo. Por fin... el silencio.",
	"bateria": "La batería se agota. La oscuridad también tiene hambre.",
	"mitad": "Ya huele a cabina. No mires atrás.",
}

var estado := "logo"
var jugador
var hud
var maletin

# mundo construido
var _luces: Array = []          # OmniLight3D por vagón
var _botones: Array = []        # por vagón: [{area, simbolo, malla, pos}]
var _puertas: Array = []        # {nodo, abierta}
var _progreso: Array = []       # avance de secuencia por vagón
var _interactuables: Array = [] # {tipo, nodo, vagon, item}
var _polvo: Array = []          # emisores de polvo por vagón

# estado de la partida
var vida := 100
var inventario: Array = []
var carteles_leidos := [false, false, false, false, false, false]
var bucles := 0
var fin_alcanzado := false
var _recarga_t := 0.0
var _palo_cd := 0.0
var _liga := false
var _horquilla := false
var _freno_listo := false

# luz y batería
var bateria := 45.0             # segundos de luz: el «2 %» del móvil
var linterna_on := false
var _t_apagon := 0.0            # cuenta hacia el apagón (120 s)
var _en_apagon := false
var _t_apagon_rest := 0.0
var _aviso_bateria := false

# paradas y ratas
var _t_parada := 75.0
var _parada_activa := false
var _ratas_vivas := 0

# flujo
var _logo_t := 0.0
var _garra_sonada := false
var _desp_t := -1.0
var en_pausa := false
var _maletin_abierto := false
var _contexto := {}
var _narrador_on := true
var _sonido_on := true
var _calidad := "FLUIDA"
var _fps_t := 0.0
var _fps_frames := 0
var _ajuste_seguridad := 0
var _mitad_dicha := false
var _latido_player: AudioStreamPlayer
var _vineta_a := 0.8
var _panico_t := 0.0

# audio
var _tren_player: AudioStreamPlayer
var _sfx_pool: Array = []
var _sfx_i := 0
var _chillido_pool: Array = []
var _narrador_players := {}
var _narrador_actual: AudioStreamPlayer

func _ready() -> void:
	_cargar_guardado()
	_crear_entorno()
	_crear_audio()
	jugador = JugadorScript.new()
	jugador.name = "Jugador"
	add_child(jugador)
	_construir_tren()
	jugador.global_position = _spawn()
	hud = HudScript.new()
	hud.juego = self
	add_child(hud)
	hud.construir()
	maletin = MaletinScript.new()
	maletin.juego = self
	add_child(maletin)
	maletin.construir()
	_aplicar_calidad(_calidad)
	_reiniciar_partida(false)
	hud.set_modo("logo")
	hud.set_texto_calidad(_calidad)
	hud.fade.color = Color(0, 0, 0, 0)
	_tren_player.play()

# ------------------------------------------------------------ entorno
func _crear_entorno() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.004, 0.004, 0.007)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.30, 0.32, 0.40)
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.adjustment_enabled = true
	env.adjustment_brightness = 0.96
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 0.82
	we.environment = env
	add_child(we)

func _mat_textura(ruta: String, escala := Vector3.ONE, color := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(ruta) as Texture2D
	m.albedo_color = color
	m.roughness = 0.94
	m.uv1_scale = escala
	m.texture_repeat = true  # en Godot 4.7 es un bool
	return m

func _mat_color(c: Color, rugosidad := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rugosidad
	m.metallic = metal
	return m

func _caja(padre: Node3D, pos: Vector3, tam: Vector3, mat: Material, colision := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	if mat:
		mi.material_override = mat
	mi.position = pos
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
		sb.position = pos
		padre.add_child(sb)
	return mi

func _plano(padre: Node3D, pos: Vector3, tam: Vector2, mat: Material, rot_y := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tam
	mi.mesh = q
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = rot_y
	padre.add_child(mi)
	return mi

# ------------------------------------------------------------ el tren
func _spawn() -> Vector3:
	return Vector3(0, 0.05, 1.7)

func _construir_tren() -> void:
	var mat_pared := _mat_textura("res://textures/pared.png", Vector3(3, 1, 1))
	var mat_pared_fin := _mat_textura("res://textures/pared.png", Vector3(1, 1, 1))
	var mat_suelo := _mat_textura("res://textures/suelo.png", Vector3(1, 4, 1))
	var mat_techo := _mat_textura("res://textures/techo.png", Vector3(1, 4, 1))
	var mat_asiento := _mat_textura("res://textures/asiento.png")
	var mat_puerta := _mat_textura("res://textures/puerta.png")
	var mat_ventana := _mat_textura("res://textures/ventana.png")
	var mat_metal := _mat_color(Color(0.23, 0.22, 0.20), 0.7, 0.35)
	for v in range(N_VAGONES):
		var z0 := v * PASO
		var vagon := Node3D.new()
		vagon.name = "Vagon%d" % (v + 1)
		add_child(vagon)
		# suelo, techo y paredes laterales (cubren también el vestíbulo:
		# que nadie se salga del tren por los lados)
		_caja(vagon, Vector3(0, -0.06, z0 + PASO / 2), Vector3(2.9, 0.12, PASO), mat_suelo)
		_caja(vagon, Vector3(0, 2.66, z0 + PASO / 2), Vector3(2.9, 0.12, PASO), mat_techo)
		_caja(vagon, Vector3(-1.45, 1.3, z0 + PASO / 2), Vector3(0.12, 2.6, PASO), mat_pared)
		_caja(vagon, Vector3(1.45, 1.3, z0 + PASO / 2), Vector3(0.12, 2.6, PASO), mat_pared)
		# el primer vagón está CERRADO por detrás: nadie sale del tren
		if v == 0:
			_caja(vagon, Vector3(0, 1.3, z0), Vector3(2.9, 2.6, 0.12), mat_pared_fin)
		# pared del fondo con hueco de puerta (o sólida en la cabina)
		if v < N_VAGONES - 1:
			_caja(vagon, Vector3(-1.05, 1.3, z0 + LARGO), Vector3(0.8, 2.6, 0.12), mat_pared_fin)
			_caja(vagon, Vector3(1.05, 1.3, z0 + LARGO), Vector3(0.8, 2.6, 0.12), mat_pared_fin)
			_caja(vagon, Vector3(0, 2.36, z0 + LARGO), Vector3(1.3, 0.48, 0.12), mat_pared_fin)
		else:
			_caja(vagon, Vector3(0, 1.3, z0 + LARGO), Vector3(2.9, 2.6, 0.12), mat_pared_fin)
		# ventanas mugrientas (sin colisión: van sobre la pared)
		for k in range(3):
			var zv := z0 + 2.6 + k * 3.6
			_plano(vagon, Vector3(-1.385, 1.72, zv), Vector2(1.5, 0.95), mat_ventana, PI / 2)
			_plano(vagon, Vector3(1.385, 1.72, zv), Vector2(1.5, 0.95), mat_ventana, -PI / 2)
		# bancos de asientos a ambos lados (pasillo central libre).
		# LECCIÓN DE FÍSICA (sondas de Zorobabel): un borde sólido a la
		# altura del ecuador de la cápsula (0,32) la ATRAPA sin salida
		# (el cojín visual llega a 0,35: la peor altura posible). Por
		# eso la colisión de la base es una caja BAJA (tope 0,22, bajo
		# el ecuador: contacto limpio de pared) y el respaldo, más
		# corto en Z, hace de tope alto. Nada de cuñas: su esquina
		# superior reproducía el mismo atasco.
		for lado in [-1.0, 1.0]:
			for k in range(3):
				var zs := z0 + 2.2 + k * 3.4
				_caja(vagon, Vector3(1.08 * lado, 0.28, zs), Vector3(0.62, 0.14, 1.7), mat_asiento, false)
				_caja(vagon, Vector3(1.30 * lado, 0.72, zs), Vector3(0.14, 0.95, 1.5), mat_asiento)
				_caja(vagon, Vector3(1.08 * lado, 0.12, zs), Vector3(0.55, 0.2, 1.6), mat_metal, false)
				_caja(vagon, Vector3(1.08 * lado, 0.11, zs), Vector3(0.62, 0.22, 1.6), mat_metal)
		# luz vieja del vagón
		var luz := OmniLight3D.new()
		luz.position = Vector3(0, 2.42, z0 + LARGO / 2)
		luz.light_color = Color(1.0, 0.84, 0.58)
		luz.light_energy = 1.15
		luz.omni_range = 6.0
		luz.omni_attenuation = 1.1
		vagon.add_child(luz)
		_luces.append(luz)
		var tubo := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.16, 0.05, 1.6)
		tubo.mesh = tm
		var tubo_mat := StandardMaterial3D.new()
		tubo_mat.albedo_color = Color(1.0, 0.9, 0.66)
		tubo_mat.emission_enabled = true
		tubo_mat.emission = Color(1.0, 0.84, 0.55)
		tubo_mat.emission_energy_multiplier = 1.6
		tubo.material_override = tubo_mat
		tubo.position = Vector3(0, 2.58, z0 + LARGO / 2)
		vagon.add_child(tubo)
		# polvo flotante (atmósfera + carga medible por calidad)
		var polvo := CPUParticles3D.new()
		polvo.amount = 14
		polvo.lifetime = 6.0
		polvo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		polvo.emission_box_extents = Vector3(1.3, 1.1, 5.5)
		polvo.direction = Vector3(0, -1, 0)
		polvo.spread = 30.0
		polvo.initial_velocity_min = 0.02
		polvo.initial_velocity_max = 0.06
		polvo.position = Vector3(0, 2.2, z0 + LARGO / 2)
		var pm := StandardMaterial3D.new()
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm.albedo_color = Color(0.8, 0.78, 0.7, 0.35)
		pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var quad := QuadMesh.new()
		quad.size = Vector2(0.02, 0.02)
		quad.material = pm
		polvo.mesh = quad
		vagon.add_child(polvo)
		_polvo.append(polvo)
		_construir_puerta(vagon, v, mat_puerta)
		_construir_cartel_y_botones(vagon, v)
		_construir_recogidas(vagon, v)
	# la palanca del freno en la cabina
	_construir_palanca_freno()

func _construir_puerta(vagon: Node3D, v: int, mat_puerta: Material) -> void:
	if v >= N_VAGONES - 1:
		_puertas.append({"nodo": null, "abierta": true})
		return
	var z0 := v * PASO
	var nodo := Node3D.new()
	nodo.position = Vector3(0, 0, z0 + LARGO)
	vagon.add_child(nodo)
	var panel := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.3, 2.12, 0.08)
	panel.mesh = bm
	panel.material_override = mat_puerta
	panel.position = Vector3(0, 1.06, 0)
	nodo.add_child(panel)
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.3, 2.12, 0.1)
	cs.shape = bs
	sb.add_child(cs)
	sb.position = Vector3(0, 1.06, 0)
	nodo.add_child(sb)
	_puertas.append({"nodo": nodo, "abierta": false})

func _construir_cartel_y_botones(vagon: Node3D, v: int) -> void:
	var z0 := v * PASO
	# el cartel extraño del vagón (en la pared derecha al entrar)
	var mat_cartel := _mat_textura("res://textures/cartel_%d.png" % (v + 1))
	_plano(vagon, Vector3(1.385, 1.55, z0 + 1.5), Vector2(0.92, 1.22), mat_cartel, -PI / 2)
	var cartel_nodo := Node3D.new()
	cartel_nodo.position = Vector3(1.1, 1.5, z0 + 1.5)
	vagon.add_child(cartel_nodo)
	_interactuables.append({"tipo": "cartel", "nodo": cartel_nodo, "vagon": v, "item": ""})
	# un cartel roto de ambiente en algunos vagones
	if v in [1, 3]:
		var mat_roto := _mat_textura("res://textures/cartel_roto.png")
		_plano(vagon, Vector3(-1.385, 1.5, z0 + 9.6), Vector2(0.92, 1.22), mat_roto, PI / 2)
	# los 5 botones de las paredes laterales (en la cabina, en el panel)
	var lista: Array = []
	var mat_boton := StandardMaterial3D.new()
	mat_boton.albedo_color = Color(0.45, 0.08, 0.06)
	mat_boton.emission_enabled = true
	mat_boton.emission = Color(0.7, 0.08, 0.05)
	mat_boton.emission_energy_multiplier = 0.7
	for i in range(5):
		var simbolo: int = i  # cada botón lleva SU símbolo; el cartel da el ORDEN
		var bx := 0.0
		var bz := 0.0
		var rot := 0.0
		if v < N_VAGONES - 1:
			var lado := -1.0 if i % 2 == 0 else 1.0
			bx = 1.36 * lado
			bz = z0 + 2.6 + i * 1.9
			rot = -PI / 2 * lado
		else:
			bx = -0.8 + i * 0.4
			bz = z0 + LARGO - 0.10
			rot = PI
		var area := Area3D.new()
		area.collision_layer = 16
		area.collision_mask = 8
		area.position = Vector3(bx, 1.45, bz)
		var cs := CollisionShape3D.new()
		var ss := SphereShape3D.new()
		ss.radius = 0.24
		cs.shape = ss
		area.add_child(cs)
		area.set_meta("vagon", v)
		area.set_meta("indice", i)
		area.body_entered.connect(_al_tocar_boton.bind(area))
		vagon.add_child(area)
		var malla := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.085; cm.bottom_radius = 0.10; cm.height = 0.07
		malla.mesh = cm
		malla.material_override = mat_boton.duplicate()
		malla.position = Vector3(bx, 1.45, bz)
		if v < N_VAGONES - 1:
			malla.rotation_degrees.z = 90.0  # eje hacia el pasillo
		else:
			malla.rotation_degrees.x = 90.0
		vagon.add_child(malla)
		# placa con el símbolo del botón
		var mat_sim := _mat_textura("res://textures/simbolo_%d.png" % simbolo)
		var px := bx
		var pz := bz
		if v < N_VAGONES - 1:
			px = 1.385 * (1.0 if bx > 0.0 else -1.0)
			_plano(vagon, Vector3(px, 1.86, pz), Vector2(0.3, 0.3), mat_sim, rot)
		else:
			_plano(vagon, Vector3(px, 1.86, pz - 0.09), Vector2(0.3, 0.3), mat_sim, PI)
		lista.append({"area": area, "simbolo": simbolo, "malla": malla, "pos": Vector3(bx, 1.45, bz)})
	_botones.append(lista)
	_progreso.append(0)

func _construir_recogidas(vagon: Node3D, v: int) -> void:
	# objetos escondidos por vagón (ver PROYECTO.md §4)
	var botin := {
		1: [["cartucho", -1.08, 2.2], ["liga", 1.08, 5.6]],
		2: [["pila", -1.08, 5.6], ["cartucho", 1.08, 9.0]],
		3: [["horquilla", -1.08, 2.2], ["cartucho", 1.08, 5.6]],
		4: [["vendaje", -1.08, 9.0], ["cartucho", 1.08, 2.2]],
		5: [["cartucho", 1.08, 2.2]],
	}
	if not botin.has(v):
		return
	var z0 := v * PASO
	for entrada in botin[v]:
		var tipo: String = entrada[0]
		var nodo := Node3D.new()
		nodo.position = Vector3(float(entrada[1]), 0.48, z0 + float(entrada[2]))
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.3, 0.12, 0.22) if tipo != "cartucho" else Vector3(0.34, 0.16, 0.24)
		mi.mesh = bm
		mi.material_override = _mat_color({
			"cartucho": Color(0.55, 0.30, 0.14), "liga": Color(0.60, 0.16, 0.14),
			"pila": Color(0.25, 0.45, 0.60), "horquilla": Color(0.40, 0.42, 0.48),
			"vendaje": Color(0.75, 0.72, 0.66)}.get(tipo, Color.GRAY), 0.7, 0.2)
		nodo.add_child(mi)
		vagon.add_child(nodo)
		_interactuables.append({"tipo": "recogida", "nodo": nodo, "vagon": v, "item": tipo})

var _palanca_nodo: Node3D
var _palanca_luz: OmniLight3D

func _construir_palanca_freno() -> void:
	var z0 := (N_VAGONES - 1) * PASO
	_palanca_nodo = Node3D.new()
	_palanca_nodo.position = Vector3(0, 0, z0 + LARGO - 0.55)
	add_child(_palanca_nodo)
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.5, 0.9, 0.3)
	base.mesh = bm
	base.material_override = _mat_color(Color(0.30, 0.26, 0.22), 0.6, 0.4)
	base.position.y = 0.45
	_palanca_nodo.add_child(base)
	var mango := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03; cm.bottom_radius = 0.03; cm.height = 0.7
	mango.mesh = cm
	var mat_rojo := StandardMaterial3D.new()
	mat_rojo.albedo_color = Color(0.55, 0.08, 0.06)
	mat_rojo.emission_enabled = true
	mat_rojo.emission = Color(0.6, 0.05, 0.04)
	mat_rojo.emission_energy_multiplier = 0.4
	mango.material_override = mat_rojo
	mango.position = Vector3(0, 1.15, 0)
	mango.rotation_degrees.x = -24.0
	_palanca_nodo.add_child(mango)
	_interactuables.append({"tipo": "palanca", "nodo": _palanca_nodo, "vagon": N_VAGONES - 1, "item": ""})

# --------------------------------------------------------------- audio
func _crear_audio() -> void:
	for nombre in ["tren_loop", "disparo", "golpe_palo", "golpe_tubo", "boton",
			"puerta", "fallo", "zarpazo", "frenazo", "clic", "latido", "recoger"]:
		var ruta := "res://audio/sfx/%s.wav" % nombre
		if ResourceLoader.exists(ruta):
			_sfx_cargar(nombre, load(ruta) as AudioStream)
	_tren_player = AudioStreamPlayer.new()
	var tren := _sfx_stream("tren_loop")
	if tren is AudioStreamWAV:
		var w := tren as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = w.get_data().size() / 2
	_tren_player.stream = tren
	_tren_player.volume_db = -13.0
	add_child(_tren_player)
	for i in range(8):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)
	for i in range(3):
		var p := AudioStreamPlayer3D.new()
		p.max_distance = 20.0
		add_child(p)
		_chillido_pool.append(p)
	_latido_player = AudioStreamPlayer.new()
	_latido_player.stream = _sfx_stream("latido")
	_latido_player.volume_db = -8.0
	add_child(_latido_player)
	# narrador pregrabado y PRECARGADO (lección R08 de Jeshua)
	for clave in LINEAS_NARRADOR.keys():
		var p := AudioStreamPlayer.new()
		var ruta := "res://audio/narrador/%s.mp3" % clave
		if ResourceLoader.exists(ruta):
			p.stream = load(ruta) as AudioStream
		p.volume_db = -2.0
		add_child(p)
		_narrador_players[clave] = p

var _sfx_streams := {}

func _sfx_cargar(nombre: String, stream: AudioStream) -> void:
	_sfx_streams[nombre] = stream

func _sfx_stream(nombre: String) -> AudioStream:
	return _sfx_streams.get(nombre, null)

func sonar(nombre: String, vol := 0.0, pitch := 1.0) -> void:
	if not _sonido_on:
		return
	var s := _sfx_stream(nombre)
	if s == null:
		return
	for i in range(_sfx_pool.size()):
		_sfx_i = (_sfx_i + 1) % _sfx_pool.size()
		var p: AudioStreamPlayer = _sfx_pool[_sfx_i]
		if not p.playing:
			p.stream = s
			p.volume_db = vol
			p.pitch_scale = pitch
			p.play()
			return

func sonar_chillido(pos: Vector3) -> void:
	if not _sonido_on:
		return
	for p in _chillido_pool:
		if not (p as AudioStreamPlayer3D).playing:
			(p as AudioStreamPlayer3D).global_position = pos
			(p as AudioStreamPlayer3D).stream = _sfx_stream("chillido1" if randf() < 0.5 else "chillido2")
			if (p as AudioStreamPlayer3D).stream == null:
				# los chillidos se cargan aparte (no están en la lista base)
				var ruta := "res://audio/sfx/chillido1.wav"
				if ResourceLoader.exists(ruta):
					_sfx_cargar("chillido1", load(ruta))
					_sfx_cargar("chillido2", load("res://audio/sfx/chillido2.wav"))
					(p as AudioStreamPlayer3D).stream = _sfx_stream("chillido1")
			(p as AudioStreamPlayer3D).play()
			return

func narrar(clave: String) -> void:
	if not _narrador_on:
		return
	var p: AudioStreamPlayer = _narrador_players.get(clave, null)
	if p == null or p.stream == null:
		# sin audio (p. ej. en pruebas): al menos el subtítulo
		hud.subtitulo(LINEAS_NARRADOR.get(clave, ""), 3.5)
		return
	if _narrador_actual and _narrador_actual.playing:
		_narrador_actual.stop()
	_narrador_actual = p
	p.play()
	hud.subtitulo(LINEAS_NARRADOR.get(clave, ""), p.stream.get_length() + 0.5)

# ------------------------------------------------------------ guardado
const RUTA_GUARDADO := "user://fobia_save.json"

func _guardar() -> void:
	var datos := {
		"carteles": carteles_leidos, "bucles": bucles, "calidad": _calidad,
		"narrador": _narrador_on, "sonido": _sonido_on, "fin": fin_alcanzado,
	}
	var f := FileAccess.open(RUTA_GUARDADO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(datos))

func _cargar_guardado() -> void:
	if not FileAccess.file_exists(RUTA_GUARDADO):
		return
	var f := FileAccess.open(RUTA_GUARDADO, FileAccess.READ)
	if f == null:
		return
	var datos = JSON.parse_string(f.get_as_text())
	if datos is Dictionary:
		var c: Array = datos.get("carteles", [])
		for i in range(mini(6, c.size())):
			carteles_leidos[i] = bool(c[i])
		bucles = int(datos.get("bucles", 0))
		_calidad = str(datos.get("calidad", "FLUIDA"))
		_narrador_on = bool(datos.get("narrador", true))
		_sonido_on = bool(datos.get("sonido", true))
		fin_alcanzado = bool(datos.get("fin", false))

# ------------------------------------------------------------ inventario
const TAM_ITEM := {
	"piedra": Vector2i(1, 1), "cartucho": Vector2i(2, 1), "vendaje": Vector2i(2, 1),
	"pila": Vector2i(1, 1), "liga": Vector2i(2, 1), "horquilla": Vector2i(2, 1),
}

func _ocupacion(excluir := -1) -> Dictionary:
	var occ := {}
	for i in range(inventario.size()):
		if i == excluir:
			continue
		var it: Dictionary = inventario[i]
		for x in range(int(it["x"]), int(it["x"]) + int(it["w"])):
			for y in range(int(it["y"]), int(it["y"]) + int(it["h"])):
				occ[Vector2i(x, y)] = i
	return occ

func _hueco(w: int, h: int) -> Vector2i:
	var occ := _ocupacion()
	for y in range(5 - h + 1):
		for x in range(8 - w + 1):
			var libre := true
			for dx in range(w):
				for dy in range(h):
					if occ.has(Vector2i(x + dx, y + dy)):
						libre = false
			if libre:
				return Vector2i(x, y)
	return Vector2i(-1, -1)

func agregar_item(tipo: String, cant := 1) -> bool:
	if tipo == "piedra" or tipo == "cartucho":
		pass
	if tipo == "piedra":
		for it in inventario:
			if it["tipo"] == "piedra":
				it["cant"] = int(it["cant"]) + cant
				return true
	var tam: Vector2i = TAM_ITEM.get(tipo, Vector2i(1, 1))
	var pos := _hueco(tam.x, tam.y)
	if pos.x < 0:
		return false
	inventario.append({"tipo": tipo, "x": pos.x, "y": pos.y, "w": tam.x, "h": tam.y, "cant": cant})
	return true

func quitar_item(i: int) -> void:
	inventario.remove_at(i)

func mover_item(i: int, cx: int, cy: int) -> bool:
	if i < 0 or i >= inventario.size():
		return false
	var it: Dictionary = inventario[i]
	var w := int(it["w"]); var h := int(it["h"])
	if cx < 0 or cy < 0 or cx + w > 8 or cy + h > 5:
		return false
	var occ := _ocupacion(i)
	for dx in range(w):
		for dy in range(h):
			if occ.has(Vector2i(cx + dx, cy + dy)):
				return false
	it["x"] = cx
	it["y"] = cy
	return true

func piedras_actuales() -> int:
	for it in inventario:
		if it["tipo"] == "piedra":
			return int(it["cant"])
	return 0

func _consumir_piedra() -> bool:
	for i in range(inventario.size()):
		if inventario[i]["tipo"] == "piedra":
			var c := int(inventario[i]["cant"]) - 1
			if c <= 0:
				inventario.remove_at(i)
			else:
				inventario[i]["cant"] = c
			return true
	return false

func _sumar_piedras(n: int) -> void:
	for it in inventario:
		if it["tipo"] == "piedra":
			it["cant"] = int(it["cant"]) + n
			return
	agregar_item("piedra", n)

func usar_item(i: int) -> void:
	if i < 0 or i >= inventario.size():
		return
	var tipo: String = inventario[i]["tipo"]
	match tipo:
		"cartucho":
			_sumar_piedras(6)
			quitar_item(i)
			hud.aviso("Cartucho abierto: +6 piedras")
		"vendaje":
			if vida >= 100:
				hud.aviso("Ya estás entero")
				return
			vida = mini(100, vida + 50)
			quitar_item(i)
			hud.aviso("Vendaje puesto: +50 de vida")
		"pila":
			bateria = minf(45.0, bateria + 40.0)
			quitar_item(i)
			hud.aviso("Pila puesta: el móvil respira")
		"piedra":
			hud.aviso("Se disparan con la HONDA")
		"liga", "horquilla":
			hud.aviso("Ya está puesta en la resortera")
	maletin.refrescar()
	_actualizar_hud_estado()

# ------------------------------------------------------------ la partida
func _reiniciar_partida(con_narrador: bool) -> void:
	vida = 100
	inventario.clear()
	agregar_item("piedra", 5)
	agregar_item("vendaje", 1)
	_progreso.fill(0)
	for d in _puertas:
		if d["nodo"] != null:
			(d["nodo"] as Node3D).position.x = 0.0
			d["abierta"] = false
	_recarga_t = 0.0
	_palo_cd = 0.0
	_liga = false
	_horquilla = false
	_freno_listo = false
	bateria = 45.0
	linterna_on = false
	jugador.linterna.light_energy = 0.0
	_t_apagon = 0.0
	_en_apagon = false
	_t_parada = 75.0
	_parada_activa = false
	_aviso_bateria = false
	_mitad_dicha = false
	for r in get_tree().get_nodes_in_group("rata"):
		r.queue_free()
	_ratas_vivas = 0
	_ratas_cola.clear()
	for p in get_tree().get_nodes_in_group("piedra"):
		p.queue_free()
	for it in _interactuables:
		if it["tipo"] == "recogida":
			it["tomado"] = false
			(it["nodo"] as Node3D).visible = true
	jugador.global_position = _spawn()
	jugador.rotation = Vector3(0, PI, 0)  # despierta mirando hacia el tren (+Z)
	jugador.pitch = 0.0
	jugador.cabeza.rotation.x = 0.0
	jugador.sentado = true
	jugador.activo = false
	_restaurar_luces()
	_actualizar_hud_estado()
	hud.set_objetivo("Despierta. Lee el cartel de este vagón.")

func _restaurar_luces() -> void:
	for luz in _luces:
		(luz as OmniLight3D).light_energy = 0.0 if _en_apagon else 1.15

func _actualizar_hud_estado() -> void:
	hud.set_estado(vida, piedras_actuales(), bateria)
	hud.set_luz_activa(linterna_on)

func vagon_de_jugador() -> int:
	return clampi(int(jugador.global_position.z / PASO), 0, N_VAGONES - 1)

func _objetivo_vagon(v: int) -> void:
	if v >= N_VAGONES - 1:
		hud.set_objetivo("La cabina: resuelve su orden y tira del freno.")
	elif carteles_leidos[v]:
		var partes: Array = []
		for s in SECUENCIAS[v]:
			partes.append(NOMBRES_SIM[s])
		hud.set_objetivo("Vagón %d — orden: %s" % [v + 1, " · ".join(partes)])
	else:
		hud.set_objetivo("Lee el cartel del vagón %d." % (v + 1))

# ------------------------------------------------------------- interfaz
func valor_palanca() -> Vector2:
	return hud.palanca.valor

func jugador_mirar(rel: Vector2) -> void:
	if estado == "juego" and not en_pausa and not _maletin_abierto:
		jugador.mirar(rel)

func saltar_intro() -> void:
	if estado == "logo":
		_ir_a_menu()
	elif estado == "desp":
		_terminar_despertar()

func ui_jugar() -> void:
	if estado != "menu":
		return
	estado = "desp"
	_desp_t = 0.0
	_reiniciar_partida(false)
	hud.set_modo("juego")
	hud.fade.color = Color(0, 0, 0, 1)

func ui_salir() -> void:
	get_tree().quit()

func ui_ciclar_calidad() -> void:
	_calidad = Calidad.siguiente(_calidad)
	_aplicar_calidad(_calidad)
	hud.set_texto_calidad(_calidad)
	_guardar()

func _aplicar_calidad(nombre: String) -> void:
	var escala := Calidad.aplicar(nombre)
	_ajuste_seguridad = 0
	var p := Calidad.perfil(nombre)
	for luz in _luces:
		(luz as OmniLight3D).omni_range = float(p["luz_rango"])
	for polvo in _polvo:
		(polvo as CPUParticles3D).amount = maxi(2, int(14.0 * float(p["particulas"])))

func set_narrador(on: bool) -> void:
	_narrador_on = on
	_guardar()

func set_sonido(on: bool) -> void:
	_sonido_on = on
	AudioServer.set_bus_mute(0, not on)
	_guardar()

func ui_pausa_toggle() -> void:
	if estado != "juego":
		return
	if en_pausa:
		ui_continuar()
	else:
		en_pausa = true
		get_tree().paused = true
		hud.mostrar_pausa(true)

func ui_continuar() -> void:
	en_pausa = false
	get_tree().paused = false
	hud.mostrar_pausa(false)

func ui_volver_menu() -> void:
	if en_pausa:
		ui_continuar()
	if _maletin_abierto:
		ui_maletin()
	_ir_a_menu()

func _ir_a_menu() -> void:
	estado = "menu"
	jugador.activo = false
	hud.set_modo("menu")
	hud.fade.color = Color(0, 0, 0, 0)
	hud.parpados(0.0)
	if not _tren_player.playing:
		_tren_player.play()

func ui_maletin() -> void:
	if estado != "juego" or en_pausa:
		return
	_maletin_abierto = not _maletin_abierto
	if _maletin_abierto:
		get_tree().paused = true
		maletin.abrir()
	else:
		get_tree().paused = false
		maletin.cerrar()

func ui_luz() -> void:
	if estado != "juego":
		return
	sonar("clic", -6.0)
	if linterna_on:
		linterna_on = false
		jugador.linterna.light_energy = 0.0
	elif bateria > 0.0:
		linterna_on = true
		jugador.linterna.light_energy = 2.6
	else:
		hud.aviso("El móvil está muerto")
	_actualizar_hud_estado()

func ui_honda() -> void:
	if estado != "juego" or en_pausa or _maletin_abierto:
		return
	if _recarga_t > 0.0:
		return
	if piedras_actuales() <= 0:
		hud.aviso("Sin piedras: recoge las que caen")
		return
	_consumir_piedra()
	var tf: Transform3D = jugador.punto_disparo()
	var dir: Vector3 = -tf.basis.z
	var piedra = PiedraScript.new()
	piedra.danina = _horquilla
	add_child(piedra)
	piedra.global_position = tf.origin + dir * 0.45 + Vector3(0, -0.04, 0)
	piedra.linear_velocity = dir * (27.0 if _liga else 20.0) + Vector3.UP * 0.3
	piedra.angular_velocity = Vector3(randf() * 4.0, randf() * 4.0, randf() * 4.0)
	_recarga_t = 0.5 if _liga else 0.8
	jugador.animar_resortera(_recarga_t)
	sonar("disparo", -3.0)
	_actualizar_hud_estado()

func ui_palo() -> void:
	if estado != "juego" or en_pausa or _maletin_abierto:
		return
	if _palo_cd > 0.0:
		return
	_palo_cd = 0.45
	jugador.animar_palo()
	var ojos: Vector3 = jugador.posicion_ojos()
	var adelante: Vector3 = -jugador.cabeza.global_transform.basis.z
	var mejor: Node3D = null
	var mejor_d := 2.2
	for r in get_tree().get_nodes_in_group("rata"):
		var d: float = (r as Node3D).global_position.distance_to(ojos)
		var hacia: Vector3 = ((r as Node3D).global_position - ojos)
		hacia.y = 0.0
		if d < mejor_d and hacia.normalized().dot(Vector3(adelante.x, 0, adelante.z).normalized()) > 0.05:
			mejor_d = d
			mejor = r
	if mejor != null:
		mejor.recibir_golpe(1, ojos)
		sonar("golpe_palo" if randf() < 0.6 else "golpe_tubo", -2.0)
	else:
		# ¿golpeó la pared? suena a tubo
		var query := PhysicsRayQueryParameters3D.create(ojos, ojos + adelante * 1.3, 1)
		var res := get_world_3d().direct_space_state.intersect_ray(query)
		if not res.is_empty():
			sonar("golpe_tubo", -5.0)

func ui_accion() -> void:
	if estado == "desp":
		_terminar_despertar()
		return
	if estado != "juego" or en_pausa or _maletin_abierto:
		return
	if _contexto.is_empty():
		return
	var tipo: String = _contexto.get("tipo", "")
	match tipo:
		"cartel":
			_leer_cartel(int(_contexto["vagon"]))
		"recogida":
			_recoger(_contexto)
		"palanca":
			_tirar_freno()
		"piedra_suelo":
			var p: Node = _contexto["nodo"]
			if is_instance_valid(p):
				_sumar_piedras(1)
				p.queue_free()
				sonar("recoger", -4.0)
				_actualizar_hud_estado()

func _leer_cartel(v: int) -> void:
	var primera: bool = not carteles_leidos[v]
	carteles_leidos[v] = true
	hud.subtitulo(LORE[v], 6.0)
	if primera:
		if v == 0:
			narrar("cartel")
		if v == N_VAGONES - 1:
			narrar("cabina")
		_guardar()
	_objetivo_vagon(v)

func _recoger(ctx: Dictionary) -> void:
	var tipo: String = ctx["item"]
	if (tipo == "liga" and _liga) or (tipo == "horquilla" and _horquilla):
		hud.aviso("Ya lo llevas puesto")
		return
	if not agregar_item(tipo, 1):
		hud.aviso("El maletín no tiene hueco")
		return
	(ctx["nodo"] as Node3D).visible = false
	ctx["tomado"] = true
	sonar("recoger", -4.0)
	if tipo == "liga":
		_liga = true
		hud.aviso("Liga reforzada: tiro rápido")
	elif tipo == "horquilla":
		_horquilla = true
		hud.aviso("Horquilla de acero puesta")
	else:
		hud.aviso("Guardado en el maletín")
	_actualizar_hud_estado()

func _tirar_freno() -> void:
	if not _freno_listo:
		hud.aviso("La palanca no cede: falta la verdad de la cabina")
		sonar("fallo", -6.0)
		return
	_final()

# ------------------------------------------------------------- botones
func _al_tocar_boton(cuerpo: Node, area: Area3D) -> void:
	if estado != "juego":
		return
	if not cuerpo.is_in_group("piedra"):
		return
	if (cuerpo as RigidBody3D).linear_velocity.length() < 2.0:
		return  # una piedra quieta apoyada no cuenta como disparo
	var v := int(area.get_meta("vagon"))
	var indice := int(area.get_meta("indice"))
	# el botón presionado es el del símbolo que su placa muestra (su índice);
	# el orden correcto lo marca la secuencia del cartel de ese vagón
	var esperado: int = SECUENCIAS[v][_progreso[v]]
	_iluminar_boton(v, indice, Color(1.6, 1.4, 0.4))
	if indice == esperado:
		_progreso[v] += 1
		sonar("boton", -3.0)
		hud.aviso("Botón %d de 5" % _progreso[v])
		if _progreso[v] >= 5:
			_abrir_puerta(v)
	else:
		_progreso[v] = 0
		sonar("fallo", -3.0)
		hud.aviso("Orden roto: la secuencia vuelve a empezar")
		_parpadeo_fuerte()

func _iluminar_boton(v: int, i: int, c: Color) -> void:
	var malla: MeshInstance3D = _botones[v][i]["malla"]
	var m := malla.material_override as StandardMaterial3D
	if m:
		m.emission = Color(0.7, 0.08, 0.05)
		m.emission_energy_multiplier = 0.7
		var tw := create_tween()
		tw.tween_property(m, "emission_energy_multiplier", 2.6, 0.08)
		tw.tween_property(m, "emission_energy_multiplier", 0.7, 0.5)

func _abrir_puerta(v: int) -> void:
	if v >= N_VAGONES - 1:
		# la «puerta» de la cabina es el freno: queda desbloqueado
		_freno_listo = true
		sonar("puerta", -2.0)
		hud.aviso("La palanca del freno quedó libre")
		narrar("cabina")
		return
	var d: Dictionary = _puertas[v]
	if d["abierta"]:
		return
	d["abierta"] = true
	sonar("puerta", -2.0)
	var nodo := d["nodo"] as Node3D
	var tw := create_tween()
	tw.tween_property(nodo, "position:x", 1.36, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if v == 2 and not _mitad_dicha:
		_mitad_dicha = true
		narrar("mitad")
	else:
		narrar("puerta")
	_guardar()

func puerta_abierta(v: int) -> bool:
	if v >= N_VAGONES - 1:
		return _freno_listo
	return bool(_puertas[v]["abierta"])

# ------------------------------------------------------- apagón y ratas
func _actualizar_apagon(delta: float) -> void:
	if _en_apagon:
		_t_apagon_rest -= delta
		if _t_apagon_rest <= 0.0:
			_en_apagon = false
			_t_apagon = 0.0
			_restaurar_luces()
		return
	_t_apagon += delta
	if _t_apagon >= 120.0:
		_en_apagon = true
		_t_apagon_rest = 18.0
		_restaurar_luces()
		narrar("apagon")

var _ratas_cola: Array = []
var _rata_spawn_t := 0.0

func _iniciar_parada() -> void:
	if _parada_activa or estado != "juego":
		return
	_parada_activa = true
	sonar("frenazo", -4.0)
	_tren_player.stop()
	var v := vagon_de_jugador()
	var n := mini(2 + v + 1, 6)
	var z0 := v * PASO
	# suben de una en una (0.8 s entre cada una): la oleada se pelea,
	# no se sufre toda a la vez
	_ratas_cola.clear()
	for i in range(n):
		var extremo := 1.2 if i % 2 == 0 else LARGO - 1.2
		_ratas_cola.append(Vector3(randf_range(-0.7, 0.7), 0.25, z0 + extremo))
	_rata_spawn_t = 0.0
	narrar("ratas")
	sonar_chillido(jugador.global_position + Vector3(0, 0, 3))

func _soltar_rata(pos: Vector3) -> void:
	var rata = RataScript.new()
	rata.juego = self
	rata.objetivo = jugador
	add_child(rata)
	rata.global_position = pos
	_ratas_vivas += 1

func _fin_parada() -> void:
	_parada_activa = false
	_t_parada = 75.0
	if estado == "juego" and not _tren_player.playing:
		_tren_player.play()

func rata_muerta(rata: Node) -> void:
	_ratas_vivas = maxi(0, _ratas_vivas - 1)
	if randf() < 0.35:
		var piedra = PiedraScript.new()
		piedra.danina = _horquilla
		add_child(piedra)
		piedra.global_position = (rata as Node3D).global_position + Vector3(0, 0.15, 0)
		piedra.linear_velocity = Vector3(0, 0.5, 0)
	if _parada_activa and _ratas_vivas <= 0 and _ratas_cola.is_empty():
		_fin_parada()

func jugador_danado(n: int, _desde: Vector3) -> void:
	if estado != "juego" or en_pausa:
		return
	vida -= n
	sonar("golpe_palo", -8.0, 0.7)
	_actualizar_hud_estado()
	if vida <= 30 and not _latido_player.playing:
		_latido_player.play()
	if vida <= 0:
		_bucle()

func _bucle() -> void:
	bucles += 1
	_guardar()
	estado = "desp"
	_desp_t = 1.2  # despertar corto del bucle
	_reiniciar_partida(false)
	hud.set_modo("juego")
	hud.fade.color = Color(0, 0, 0, 1)
	narrar("bucle")
	# el conocimiento persiste: los objetivos recuerdan los carteles
	_objetivo_vagon(0)

func _final() -> void:
	estado = "fin"
	fin_alcanzado = true
	_guardar()
	jugador.activo = false
	sonar("frenazo", 0.0)
	_tren_player.stop()
	_latido_player.stop()
	narrar("final")
	hud.set_modo("fin")
	hud._fin_lbl.text = "Bucles: %d · El tren, por fin, se detuvo.\nAmanecía cuando abriste los ojos fuera del vagón." % bucles
	hud.fade.color = Color(0, 0, 0, 0)

# -------------------------------------------------------------- proceso
func _process(delta: float) -> void:
	match estado:
		"logo":
			_logo_t += delta
			hud.logo_set_alfa(clampf(_logo_t / 1.8, 0.0, 1.0))
			if _logo_t >= 2.1 and not _garra_sonada:
				_garra_sonada = true
				sonar("zarpazo", -2.0)
			if _logo_t >= 2.1:
				hud.garra_set_alfa(clampf((_logo_t - 2.1) / 0.3, 0.0, 1.0))
			if _logo_t >= 4.4:
				_ir_a_menu()
		"desp":
			if _desp_t >= 0.0:
				_desp_t += delta
				_proceso_despertar()
		"juego":
			_proceso_juego(delta)
	# parpadeo de las luces viejas (siempre: el tren respira)
	_parpadeo_luces(delta)

var _parp_t := 0.0

func _parpadeo_luces(delta: float) -> void:
	if _en_apagon or estado == "logo":
		return
	_parp_t += delta
	if _parp_t < 0.09:
		return
	_parp_t = 0.0
	var i := randi() % _luces.size()
	var luz := _luces[i] as OmniLight3D
	var base := 1.15
	if estado == "desp":
		base = 0.7  # al despertar, la luz agoniza
	luz.light_energy = base * randf_range(0.72, 1.05)
	if randf() < 0.05:
		luz.light_energy = base * 0.25  # caída breve y fea

func _parpadeo_fuerte() -> void:
	for luz in _luces:
		(luz as OmniLight3D).light_energy = 0.2
	await get_tree().create_timer(0.16).timeout
	_restaurar_luces()

func _proceso_despertar() -> void:
	# ojos que se abren a parpadeos; la luz parpadea; luego te levantas
	hud.set_vineta(0.94)
	var t := _desp_t
	if t < 3.4:
		var fase := fmod(t, 1.1)
		var abre := clampf(fase / 0.5, 0.0, 1.0) * clampf(t / 3.0, 0.25, 1.0)
		hud.parpados(1.0 - abre)
		hud.fade.color = Color(0, 0, 0, 1.0 - clampf(t / 3.2, 0.0, 0.85))
	else:
		_terminar_despertar()

func _terminar_despertar() -> void:
	if estado != "desp":
		return
	_desp_t = -1.0
	estado = "juego"
	jugador.sentado = false
	jugador.activo = true
	hud.parpados(0.0)
	hud.fade.color = Color(0, 0, 0, 0)
	_restaurar_luces()
	narrar("despertar")
	_objetivo_vagon(vagon_de_jugador())
	_actualizar_hud_estado()

func _proceso_juego(delta: float) -> void:
	if en_pausa or _maletin_abierto:
		return
	# red de seguridad: si algo lo saca del tren, vuelve a su asiento
	if jugador.global_position.y < -4.0:
		jugador.global_position = _spawn()
		jugador.velocity = Vector3.ZERO
	# bordes borrosos: base siempre; el apagón los cierra del todo y el
	# pánico de las ratas los hace latir
	_panico_t += delta
	var vineta_obj := 0.8
	if _en_apagon:
		vineta_obj = 1.0
	elif _parada_activa:
		vineta_obj = 0.9 + 0.1 * sin(_panico_t * 9.0)
	_vineta_a = lerpf(_vineta_a, vineta_obj, 1.0 - exp(-3.0 * delta))
	hud.set_vineta(_vineta_a)
	_recarga_t = maxf(0.0, _recarga_t - delta)
	hud.set_honda_recargando(_recarga_t > 0.0)
	_palo_cd = maxf(0.0, _palo_cd - delta)
	_actualizar_apagon(delta)
	# batería del móvil
	if linterna_on:
		bateria = maxf(0.0, bateria - delta)
		if bateria <= 11.0 and not _aviso_bateria:
			_aviso_bateria = true
			narrar("bateria")
		if bateria <= 0.0:
			linterna_on = false
			jugador.linterna.light_energy = 0.0
		_actualizar_hud_estado()
	# paradas del tren
	if not _parada_activa:
		_t_parada -= delta
		if _t_parada <= 0.0:
			_iniciar_parada()
	else:
		if not _ratas_cola.is_empty():
			_rata_spawn_t -= delta
			if _rata_spawn_t <= 0.0:
				_rata_spawn_t = 0.8
				_soltar_rata(_ratas_cola.pop_front())
		elif _ratas_vivas <= 0:
			_fin_parada()
	# latido con poca vida
	if vida > 30 and _latido_player.playing:
		_latido_player.stop()
	# contexto de ACCIÓN
	_actualizar_contexto()
	# red de seguridad FPS (patrón de la casa: baja la escala, no el contenido)
	_fps_t += delta
	_fps_frames += 1
	if _fps_t >= 2.5:
		var fps := _fps_frames / _fps_t
		_fps_t = 0.0
		_fps_frames = 0
		if fps < 42.0 and _ajuste_seguridad < 3:
			_ajuste_seguridad += 1
			var vp := get_viewport()
			vp.scaling_3d_scale = maxf(0.45, vp.scaling_3d_scale * 0.9)

func _actualizar_contexto() -> void:
	_contexto = {}
	var ojos: Vector3 = jugador.posicion_ojos()
	var adelante: Vector3 = -jugador.cabeza.global_transform.basis.z
	var mejor_punt := 0.45
	# piedras caídas recogibles (radio generoso: recoger no debe fallar)
	for p in get_tree().get_nodes_in_group("piedra_suelo"):
		var d: float = (p as Node3D).global_position.distance_to(ojos)
		if d < 2.3:
			_contexto = {"tipo": "piedra_suelo", "nodo": p}
			hud.set_accion("RECOGER PIEDRA")
			return
	for it in _interactuables:
		var nodo := it["nodo"] as Node3D
		if not nodo.visible or bool(it.get("tomado", false)):
			continue
		var hacia: Vector3 = nodo.global_position + Vector3(0, 0.2, 0) - ojos
		var d := hacia.length()
		var lim := 2.7 if it["tipo"] == "cartel" else 2.3
		if d > lim:
			continue
		var punt: float = hacia.normalized().dot(adelante)
		if punt > mejor_punt:
			mejor_punt = punt
			_contexto = it
	if _contexto.is_empty():
		hud.set_accion("")
	else:
		match str(_contexto.get("tipo", "")):
			"cartel":
				hud.set_accion("LEER CARTEL")
			"recogida":
				hud.set_accion("RECOGER")
			"palanca":
				hud.set_accion("TIRAR DEL FRENO" if _freno_listo else "FRENO")

# -------------------------------------------------- API para el autotest
func estado_actual() -> String:
	return estado

func debug_acelerar_apagon() -> void:
	_t_apagon = 119.5

func debug_parada_tren() -> void:
	_t_parada = 0.01

func debug_danar(n: int) -> void:
	jugador_danado(n, jugador.global_position)

## Solo relojes (las interacciones del autotest van por tacto real):
## aplaza la parada y el apagón para que las fases largas de la batería
## sean deterministas; ambos eventos se prueban aparte con sus disparos.
func debug_postergar_eventos() -> void:
	_t_parada = 75.0
	if not _en_apagon:
		_t_apagon = 0.0

func progreso_secuencia(v: int) -> int:
	return _progreso[v]

func cartel_leido(v: int) -> bool:
	return carteles_leidos[v]

func bucles_num() -> int:
	return bucles

func ratas_vivas() -> int:
	return _ratas_vivas

func oleada_activa() -> bool:
	return _parada_activa

func bateria_actual() -> float:
	return bateria

func linterna_encendida() -> bool:
	return linterna_on

func en_apagon_activo() -> bool:
	return _en_apagon

func vida_actual() -> int:
	return vida

func boton_pos(v: int, i: int) -> Vector3:
	return _botones[v][i]["pos"]

func puerta_pos_z(v: int) -> float:
	return v * PASO + LARGO
