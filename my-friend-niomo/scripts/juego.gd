extends Node3D
## ALDEA SERENA — pegamento principal (coordinador). Ver CONTRATO.md.
## Estados MENU / JUEGO; 10 mundos en una escena (islas cada 300 m en X);
## puertas con fundido; 1 llama por mundo; viento global (reloj_clima +
## viento) que mueve hierba, copas, ropa y lluvia; el tren cruza el hub.

const MUNDOS := 10
const GRADOS := {
	1: [Color(1.03, 1.0, 0.95), 1.06, 1.12],
	2: [Color(0.96, 1.05, 0.97), 1.05, 1.15],
	3: [Color(1.06, 1.0, 0.92), 1.05, 1.12],
	4: [Color(0.94, 0.99, 1.08), 1.0, 0.85],
	5: [Color(1.08, 1.0, 0.88), 1.10, 0.95],
	6: [Color(0.95, 0.99, 1.06), 1.02, 0.9],
	7: [Color(0.94, 1.0, 1.05), 0.95, 0.8],
	8: [Color(1.07, 0.99, 0.9), 1.06, 1.12],
	9: [Color(0.9, 0.96, 1.1), 1.05, 1.0],
	10: [Color(1.05, 1.0, 0.94), 1.05, 1.1],
}

var estado := "MENU"
var captura_modo := false
var mundo_actual := 1
var llamas := 0
var progreso_extra := -1.0  # >=0 fuerza el progreso de mood (capturas)

# --- calidad y red de seguridad FPS (v1.2) ---
## OBJETIVO DE RENDIMIENTO (orden de Darrin, 2026-12-08): fluidez en
## GAMA BAJA. DISPOSITIVO SUELO: Tecno Spark Go 2023 — Helio A22
## (4× Cortex-A53), GPU PowerVR GE8320, 3-4 GB RAM, 720×1612: si corre
## fluido ahí, corre en todo lo que está por encima (Helio G81/G85,
## Mali-G52: Tecno Spark, Infinix Hot, Redmi A/C, su Redmi 14C).
## TRES niveles según el tipo de teléfono (v1.2.1, orden de Darrin):
## BAJA — emergencia fluida para la gama más débil (suelo: Spark Go
##   2023): escala 0.60 (0.55 en suelo), partículas ×0.35 (×0.30),
##   atlas de sombras 512, SIN MSAA y SIN glow.
## FLUIDA — la clase del Redmi 14C (Mali-G52): escala 0.70,
##   partículas ×0.6, atlas 1024, MSAA 2×, glow.
## ALTA — GPU claramente fuerte: la configuración v1.1 tal cual
##   (0.85, atlas 4096, partículas ×1, MSAA 2×, glow).
## La autodetección fija el arranque (suelo → BAJA; fuerte → ALTA;
## el resto → FLUIDA) y OPCIONES/PAUSA permite elegir a mano.
var calidad := "FLUIDA"
var _perfil_mult := 0.6
## true en el dispositivo suelo (PowerVR GE8320 / GPU desconocida):
## FLUIDA se aprieta un punto más y la red FPS actúa antes.
var _suelo_bajo := false
## Red anti-trabas calibrada para gama baja: si los FPS sostenidos caen
## bajo 50, suelta carga en escalones (partículas → escala → glow) en
## vez de congelarse. Las sondas la apagan con red_fps_activa=false.
var red_fps_activa := true
var nivel_seguridad_fps := 0
var _fps_ema_ms := 16.7
var _fps_eval_t := 0.0

var _defs := {}
var _raices := {}
var _constructores := {}
var _climas := {}
var _faroles := {}   # id -> {luz_mesh, omni, pos, encendido}
var _puertas := {}   # id -> Array[Puerta]
var _copas := {}     # id -> Array[MeshInstance3D]
var _aguas := {}     # id -> Array[StandardMaterial3D]
var _ropas: Array = []

var _ambiente: Ambiente
var _we: WorldEnvironment
var _sol: DirectionalLight3D
var _jugador: Jugador
var _camara: Camara
var _hud: HUD
var _tren: Tren
var _post_mat: ShaderMaterial
var _fade: ColorRect
var _luciernagas_hub: Node3D
var _reloj := 0.0
var _transicion := false
var _sin_puertas := 0.0
var _vientos := {}   # id -> GPUParticles3D de ráfagas visibles
var _viento_mat: ParticleProcessMaterial = null
var _rafaga_t := 0.0
var _e_prev := false
# --- audio: ambiente por mundo + tensión adaptativa + trol posicional ---
const AMBIENTES := {
	1: ["amb_lluvia", -13.0, 1.0], 2: ["amb_bosque", -12.0, 1.0],
	3: ["amb_mar", -11.0, 1.0], 4: ["amb_viento", -13.0, 0.8],
	5: ["amb_viento_suave", -17.0, 0.9], 6: ["amb_viento", -10.0, 1.12],
	7: ["amb_lago", -12.0, 1.0], 8: ["amb_viento_suave", -12.0, 1.05],
	9: ["amb_noche", -12.0, 1.0], 10: ["amb_mar", -16.0, 0.85]}
var _cache_streams := {}   # v1.2.1: flujos precargados (ver _crear_audio)
var _amb: AudioStreamPlayer
var _tension: AudioStreamPlayer
var _sfx_llama: AudioStreamPlayer
var _sfx_victoria: AudioStreamPlayer
var _sfx_rama: AudioStreamPlayer
var _amb_clave := ""
var _amb_vol := -14.0
var _voz_trol: AudioStreamPlayer3D
var _pies_trol: AudioStreamPlayer3D
var _rama_trol: AudioStreamPlayer3D
var _trol_paso_t := 0.0
var _trol_estado_prev := ""
var _rama_t := 7.0
var _puerta_cerca: Puerta = null   # puerta cuya área pisa el jugador (auto-reintento)
var _troll: Troll
var _escondites: Array = []   # posiciones GLOBALES de los árboles huecos (mundo 4)
# --- v1.2: hostigadores (cuervos W5 / ardillas W6 / saltamontes W7),
# --- la Sombra del mundo 10 y la máquina de cinemáticas + créditos
var _hostigadores := {}       # id -> Hostigadores
var _sombra: Sombra = null
var _en_cine := false
var _cine_modo := ""          # "" | "muerte" | "victoria" | "creditos"
var _cine_t := 0.0
var _cine_capa: CanvasLayer = null
var _cine_fondo: ColorRect = null
var _cine_cara: Sprite2D = null
var _cine_mano: Sprite2D = null
var _cine_corredor: AnimatedSprite2D = null
var _cine_luz: Sprite2D = null
var _cine_cara_sombra: Sprite2D = null
var _cine_humos: Array = []
var _cine_texto: Label = null
var _creditos_caja: VBoxContainer = null
var _creditos_y := 0.0
const CINE_TEX := {
	"niomo": "res://textures/cara_niomo.png",
	"subiendo": "res://textures/cara_subiendo.png",
	"boca": "res://textures/cara_boca.png",
	"sombra": "res://textures/cara_sombra.png",
	"luz": "res://textures/cara_luz.png",
	"mano": "res://textures/mano_sombra.png",
	"humo": "res://textures/humo.png",
	"punto": "res://textures/punto.png",
}
var _sacudida := 0.0
var _sin_atrapar := 0.0
var ultimo_bloqueo := ""
var _oclusores := {}          # raíz de prop -> {alpha, mats}

static func origen(id: int) -> Vector3:
	return Vector3((id - 1) * 300.0, 0, 0)

func _ready() -> void:
	_ambiente = Ambiente.new()
	add_child(_ambiente)
	_we = _ambiente.crear_entorno()
	add_child(_we)
	_sol = DirectionalLight3D.new()
	_sol.shadow_enabled = true
	_sol.directional_shadow_max_distance = 90.0
	_sol.shadow_bias = 0.06
	add_child(_sol)

	for id in range(1, MUNDOS + 1):
		_construir_mundo(id)
	# con todas las definiciones conocidas, cada portal se tiñe con los
	# colores de cielo de SU mundo destino (su firma al otro lado)
	for wid in _puertas.keys():
		for p in _puertas[wid]:
			var puerta := p as Puerta
			var ddef: Dictionary = _defs[puerta.destino]
			puerta.set_destino_colores(ddef["cielo_top"], ddef["cielo_horizonte"])

	# luciérnagas de celebración en el hub (apagadas hasta la victoria)
	_luciernagas_hub = _ambiente.crear_clima("luciernagas")
	_luciernagas_hub.position = origen(1)
	_raices[1].add_child(_luciernagas_hub)
	_ambiente.set_clima_intensidad(_luciernagas_hub, 0.0)

	_jugador = Jugador.new()
	_jugador.add_to_group("jugador")
	add_child(_jugador)
	if _troll:
		_troll.jugador = _jugador
	for wid in _hostigadores.keys():
		(_hostigadores[wid] as Hostigadores).jugador = _jugador
	if _sombra:
		_sombra.jugador = _jugador
	_jugador.teletransportar(origen(1) + (_defs[1]["spawn"] as Vector3), 0.0)

	_camara = Camara.new()
	add_child(_camara)
	_camara.fijar_origen(origen(1))

	_montar_post()
	_montar_fade()

	_hud = HUD.new()
	add_child(_hud)
	_crear_audio()
	_hud.jugar.connect(_on_jugar)
	_hud.salir.connect(func() -> void: get_tree().quit())
	_hud.seguir_explorando.connect(func() -> void: _hud.ocultar_victoria())
	_hud.reiniciar_mision.connect(_reiniciar_mision)
	_hud.salir_al_menu.connect(_volver_al_menu)
	_hud.set_llamas(0, MUNDOS)
	_hud.calidad_cambiada.connect(aplicar_calidad)
	var calidad_inicial := _hud.calidad
	if not captura_modo:
		_suelo_bajo = _es_suelo_bajo()
		calidad_inicial = _calidad_detectada()
		_hud.calidad = calidad_inicial
	aplicar_calidad(calidad_inicial)
	red_fps_activa = not captura_modo
	if captura_modo:
		_hud.visible = false
		estado = "JUEGO"
		_jugador.activo = true
	else:
		_hud.mostrar_menu("My Friend Ñiomo")
		_hud.set_modo_juego(false)
		if get_tree().current_scene == self:
			_splash()
	_activar_mundo(1, false)
	_actualizar_mision()

func _construir_mundo(id: int) -> void:
	var script: GDScript = load("res://scripts/mundos/mundo_%02d.gd" % id)
	var def: Dictionary = script.def()
	_defs[id] = def
	var raiz := Node3D.new()
	_raices[id] = raiz
	raiz.name = "Mundo_%02d" % id
	raiz.position = origen(id)
	add_child(raiz)
	var c := Constructor.new()
	raiz.add_child(c)
	_constructores[id] = c
	c.suelo(44.0, 32.0, def["suelo_tex"], def["suelo_tint"], def.get("suelo_rep", 12.0))
	c.borde()
	script.construir(c)
	# farol del mundo
	var fpos: Vector3 = def["farol"]
	var luz_mesh := c.farol_visual(fpos)
	var omni := OmniLight3D.new()
	omni.position = fpos + Vector3(0, 2.3, 0)
	omni.light_color = Color(1.0, 0.62, 0.25)
	omni.light_energy = 0.0
	omni.omni_range = 7.0
	c.add_child(omni)
	# v1.1: SIN área de proximidad. La llama SOLO se enciende pulsando
	# ACCIÓN cerca del farol (ver _interactuar); pasar por un lado ya no
	# la enciende sola (era la queja de Darrin jugando la v1.0).
	_faroles[id] = {"luz": luz_mesh, "omni": omni, "pos": fpos, "encendido": false}
	# puertas del mundo
	var lista: Array = []
	for p_def in def["puertas"]:
		c.puerta_visual(p_def["pos"], p_def["ry"], p_def["estilo"], p_def.get("letrero", ""))
		var puerta := Puerta.crear(p_def)
		raiz.add_child(puerta)
		puerta.body_entered.connect(_on_puerta.bind(puerta))
		puerta.body_exited.connect(_on_puerta_salida.bind(puerta))
		lista.append(puerta)
	_puertas[id] = lista
	# clima del mundo
	var clima := _ambiente.crear_clima(def["clima"])
	raiz.add_child(clima)
	_climas[id] = clima
	var viento_p := _crear_viento(def)
	raiz.add_child(viento_p)
	_vientos[id] = viento_p
	# tren solo en el hub
	if id == 1:
		_tren = Tren.new()
		raiz.add_child(_tren)
	# el trol gigante vive en el mundo 4
	if def.has("troll"):
		_troll = Troll.new()
		_troll.patrulla = []
		for p in def["patrulla"]:
			_troll.patrulla.append(origen(id) + (p as Vector3))
		_troll.siesta = origen(id) + (def["siesta"] as Vector3)
		# OJO: patrulla/siesta van en GLOBALES (así los usa troll.gd), pero
		# `position` es LOCAL a la raíz del mundo: se coloca con el punto crudo.
		_troll.position = (def["patrulla"] as Array)[0] as Vector3
		raiz.add_child(_troll)
		_troll.atrapado.connect(_on_atrapado)
		_voz_trol = _player3d_trol("res://audio/rugido.ogg", 0.72, Vector3(0, 2.4, 0))
		_pies_trol = _player3d_trol("res://audio/paso_trol.wav", 1.0, Vector3(0, 0.2, 0))
		_rama_trol = _player3d_trol("res://audio/rama1.ogg", 1.0, Vector3(0, 1.2, 0))
		for e in def["escondites"]:
			_escondites.append(origen(id) + (e as Vector3))
	# v1.2 — hostigadores: UN sistema, tres pieles (orden de Darrin).
	# Viven como hijos de la raíz del mundo (posiciones LOCALES, como el
	# trol); el juego los activa al entrar y los calma/dispersa al
	# encender la llama de su mundo. Presupuesto del dispositivo suelo.
	if id == 5:
		var cuervos := Hostigadores.new()
		raiz.add_child(cuervos)
		cuervos.configurar("vuelo", 6, "res://textures/cuervo_a.png",
			"res://textures/cuervo_b.png", 0.0058, 4.4, 0.6,
			[Vector3(20, 3, 0)], "res://audio/graznido.wav", -6.0)
		cuervos.atrapado.connect(_on_hostigado.bind(5))
		_hostigadores[5] = cuervos
	elif id == 6:
		var ardillas := Hostigadores.new()
		raiz.add_child(ardillas)
		ardillas.configurar("correr", 5, "res://textures/ardilla_a.png",
			"res://textures/ardilla_b.png", 0.0038, 3.4, 0.55,
			[Vector3(-14, 0, -6), Vector3(10, 0, -9), Vector3(16, 0, 4),
			 Vector3(-6, 0, 8), Vector3(5, 0, 11)],
			"res://audio/ardilla.wav", -8.0)
		ardillas.atrapado.connect(_on_hostigado.bind(6))
		_hostigadores[6] = ardillas
	elif id == 7:
		var saltamontes := Hostigadores.new()
		raiz.add_child(saltamontes)
		saltamontes.configurar("saltos", 7, "res://textures/saltamontes_a.png",
			"res://textures/saltamontes_b.png", 0.0035, 3.4, 0.5,
			[Vector3(-6, 0, 8), Vector3(6, 0, 9), Vector3(-10, 0, -2),
			 Vector3(9, 0, -4), Vector3(0, 0, 12), Vector3(-3, 0, -9),
			 Vector3(12, 0, 6)],
			"res://audio/saltamontes.wav", -10.0)
		saltamontes.atrapado.connect(_on_hostigado.bind(7))
		_hostigadores[7] = saltamontes
	# v1.2 — EL ÑIOMO SOMBRA vive en el mundo 10 (ver scripts/sombra.gd)
	if id == 10:
		_sombra = Sombra.new()
		_sombra.position = _sombra.hogar
		raiz.add_child(_sombra)
		_sombra.tocado.connect(_on_sombra_tocado)
	# recoger copas y aguas para animación
	var copas: Array = []
	var aguas: Array = []
	_recoger(c, copas, aguas)
	_copas[id] = copas
	_aguas[id] = aguas
	_ropas = get_tree().get_nodes_in_group("ropa") if id == 1 else _ropas
	raiz.visible = false
	raiz.process_mode = Node.PROCESS_MODE_DISABLED

func _recoger(n: Node, copas: Array, aguas: Array) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.is_in_group("copas"):
			mi.set_meta("rz0", mi.rotation.z)
			mi.set_meta("rx0", mi.rotation.x)
			mi.set_meta("fase", mi.global_position.x * 0.7 + mi.global_position.z * 0.5)
			copas.append(mi)
		if mi.is_in_group("aguas") and mi.mesh is PlaneMesh:
			var m := (mi.mesh as PlaneMesh).material as StandardMaterial3D
			if m != null:
				aguas.append(m)
	for hijo in n.get_children():
		_recoger(hijo, copas, aguas)

func _montar_post() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 2
	add_child(capa)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post_mat = ShaderMaterial.new()
	_post_mat.shader = load("res://scripts/tiltshift.gdshader")
	rect.material = _post_mat
	capa.add_child(rect)

func _montar_fade() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 8
	add_child(capa)
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_fade)

# ------------------------------------------------------------------ mundos
func _progreso_mundo(id: int) -> float:
	if progreso_extra >= 0.0:
		return progreso_extra
	var p := float(llamas) / float(MUNDOS)
	return p if id == 1 else p * 0.35

func _activar_mundo(id: int, con_fade := true) -> void:
	mundo_actual = id
	for otro in range(1, MUNDOS + 1):
		var r: Node3D = _raices[otro]
		var activo := otro == id
		r.visible = activo
		r.process_mode = Node.PROCESS_MODE_INHERIT if activo else Node.PROCESS_MODE_DISABLED
	var def: Dictionary = _defs[id]
	_ambiente.aplicar(_we, _sol, def, _progreso_mundo(id))
	var g: Array = GRADOS[id]
	_post_mat.set_shader_parameter("region_tint", g[0])
	_post_mat.set_shader_parameter("grado_contraste", g[1])
	_post_mat.set_shader_parameter("grado_saturacion", g[2])
	# intensidad de clima: en el hub la lluvia amaina con las llamas
	if id == 1 and def["clima"] == "lluvia":
		_ambiente.set_clima_intensidad(_climas[1], 1.0 - 0.7 * _progreso_mundo(1))
	else:
		_ambiente.set_clima_intensidad(_climas[id], 1.0)
	_cambiar_ambiente(id)
	if _tren:
		_tren.activo = id == 1
	if _troll:
		_troll.activo = id == 4 and estado == "JUEGO"
	# v1.2: hostigadores — solo el del mundo activo trabaja; al entrar,
	# arranca según la llama de SU mundo (apagada = caza; encendida =
	# disperso/calmo para siempre). Las sondas pueden apagarlos con
	# su propio flag `activo` (Hostigadores lo respeta en su bucle).
	for wid in _hostigadores.keys():
		var h := _hostigadores[wid] as Hostigadores
		if wid == id:
			h.al_activar(bool((_faroles[wid] as Dictionary)["encendido"]))
		elif h.estado != "inactivo":
			h.estado = "inactivo"
			h._ocultar()
	# v1.2: la Sombra despierta en el mundo 10 mientras su llama siga
	# apagada; con la luz encendida ya no existe en el mundo.
	if _sombra:
		var luz10 := bool((_faroles[10] as Dictionary)["encendido"])
		_sombra.activo = id == 10 and estado == "JUEGO" and not luz10 and not _en_cine
		if id == 10 and not luz10:
			_sombra.reiniciar()
		elif id == 10 and luz10:
			_sombra.disipar()
	_viento_mat = (_vientos[id] as GPUParticles3D).process_material as ParticleProcessMaterial
	# v1.2.1: los multiplicadores de partículas se aplican por mundo
	# activo (ver _aplicar_mult_particulas): al entrar, este mundo
	# adopta el perfil y el escalón de red FPS vigentes.
	_aplicar_mult_particulas()
	_camara.fijar_origen(origen(id))
	_actualizar_mision()

# ------------------------------------------------------------- misiones
## Cadena de misiones: la llama del mundo N abre las puertas al mundo N+1.
func desbloqueado(id: int) -> bool:
	if id <= 1:
		return true
	return (_faroles[id - 1] as Dictionary)["encendido"]

func _mision_actual() -> int:
	for id in range(1, MUNDOS + 1):
		if not (_faroles[id] as Dictionary)["encendido"]:
			return id
	return 0

func _actualizar_mision() -> void:
	if _hud == null:
		return
	var m := _mision_actual()
	if m == 0:
		_hud.set_objetivo("¡Las diez llamas brillan!")
	elif m == mundo_actual:
		_hud.set_objetivo("Misión: enciende la llama de %s" % _defs[m]["nombre"])
	else:
		_hud.set_objetivo("Misión: viaja a %s y enciende su llama" % _defs[m]["nombre"])
	# estado de cada puerta según la cadena de misiones: abierta = portal
	# vivo (destello del destino, arcos, chispas, sin colisión); cerrada
	# = hoja sólida y plain con luz roja. Se actualiza en el instante en
	# que una misión se cumple (esta función se llama al encender).
	for wid in _puertas.keys():
		for p in _puertas[wid]:
			var puerta := p as Puerta
			puerta.set_portal(desbloqueado(puerta.destino))

func _on_puerta_salida(body: Node3D, puerta: Puerta) -> void:
	if body == _jugador and _puerta_cerca == puerta:
		_puerta_cerca = null

func _on_puerta(body: Node3D, puerta: Puerta) -> void:
	if body == _jugador:
		_puerta_cerca = puerta
	if body != _jugador or _transicion or estado != "JUEGO" or _sin_puertas > 0.0:
		return
	if not puerta.activa:
		return
	if not desbloqueado(puerta.destino):
		ultimo_bloqueo = _defs[puerta.destino]["nombre"]
		_hud.aviso("Puerta cerrada · Misión: enciende la llama de %s" % _defs[puerta.destino - 1]["nombre"])
		_sin_puertas = 1.6
		return
	_transicion = true
	_jugador.activo = false
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.35)
	tw.tween_callback(_cambiar_mundo.bind(puerta))
	tw.tween_interval(0.1)
	tw.tween_property(_fade, "color:a", 0.0, 0.4)
	tw.tween_callback(func() -> void:
		_transicion = false
		_sin_puertas = 1.2
		_jugador.activo = true)

func _cambiar_mundo(puerta: Puerta) -> void:
	_puerta_cerca = null
	var dest := puerta.destino
	var tag := puerta.destino_tag
	var llegada: Dictionary = {}
	for p_def in _defs[dest]["puertas"]:
		if p_def["tag"] == tag:
			llegada = p_def
			break
	_activar_mundo(dest)
	var lp: Vector3 = llegada.get("pos", _defs[dest]["spawn"])
	# La llegada se coloca del lado de la puerta que mira al centro del mundo
	# (todas las puertas están en los bordes): así nunca cae fuera ni en la pared.
	var hacia_centro := Vector3(-lp.x, 0, -lp.z)
	if hacia_centro.length() < 0.5:
		var ry: float = llegada.get("ry", 0.0)
		hacia_centro = Vector3(sin(ry), 0, cos(ry))
	else:
		hacia_centro = hacia_centro.normalized()
	var destino_pos: Vector3
	if llegada.has("llegada"):
		# aterrizaje propio de la puerta (ver mundo_01: m04 y m08)
		destino_pos = origen(dest) + (llegada["llegada"] as Vector3) + Vector3(0, 0.1, 0)
	else:
		destino_pos = origen(dest) + lp + hacia_centro * 2.1 + Vector3(0, 0.1, 0)
	_jugador.teletransportar(destino_pos, 0.0)
	_camara.global_position = destino_pos + Vector3(0, 7.4, 9.8)
	_camara.look_at(destino_pos + Vector3(0, 0.3, -1.6), Vector3.UP)
	_hud.aviso(_defs[dest]["nombre"])

## Enciende la llama de un mundo. ÚNICO camino: _interactuar() (botón
## ACCIÓN o tecla E) con Ñiomo a ≤2,8 m. Nada de encendido por proximidad.
func _encender_farol(id: int) -> void:
	if estado != "JUEGO":
		return
	var f: Dictionary = _faroles[id]
	if f["encendido"]:
		return
	f["encendido"] = true
	(f["luz"] as MeshInstance3D).material_override = (_constructores[id] as Constructor).mat_farol_luz
	(f["omni"] as OmniLight3D).light_energy = 2.4
	llamas += 1
	_sfx_llama.play()
	_hud.set_llamas(llamas, MUNDOS)
	_actualizar_mision()
	_hud.aviso("¡Llama encendida en %s! (%d/10)" % [_defs[id]["nombre"], llamas])
	_ambiente.aplicar(_we, _sol, _defs[mundo_actual], _progreso_mundo(mundo_actual))
	if mundo_actual == 1:
		_ambiente.set_clima_intensidad(_climas[1], 1.0 - 0.7 * _progreso_mundo(1))
	# v1.2: con la llama encendida, los hostigadores de este mundo se
	# acaban PARA SIEMPRE (los cuervos se dispersan; ardillas y
	# saltamontes se calman en sus hogares).
	if _hostigadores.has(id):
		var h := _hostigadores[id] as Hostigadores
		if h.modo == "vuelo":
			h.dispersar()
		else:
			h.calmar()
	if id == 10 and _sombra:
		_sombra.activo = false
		if llamas >= MUNDOS:
			# LA LUZ FINAL: cinemática de victoria → créditos → victoria.
			# _victoria() se llama al cerrar los créditos.
			_iniciar_cine("victoria")
			return
		# (solo alcanzable por depuración) la luz disipa a la Sombra
		_sombra.disipar()
	if llamas >= MUNDOS:
		_victoria()

func _victoria() -> void:
	_sfx_victoria.play()
	_ambiente.set_clima_intensidad(_luciernagas_hub, 1.0)
	for id in range(1, MUNDOS + 1):
		((_faroles[id])["omni"] as OmniLight3D).light_energy = 2.6
	_hud.mostrar_victoria()

func _on_jugar() -> void:
	_hud.ocultar_menu()
	_hud.set_modo_juego(true)
	estado = "JUEGO"
	_jugador.activo = true
	if _troll:
		_troll.activo = mundo_actual == 4
	_actualizar_mision()
	_hud.aviso("Misión: enciende la llama de Aldea Serena")

# ------------------------------------------------------------------ pausa
## «Reiniciar misión» del menú de pausa: Ñiomo vuelve a la entrada del
## mundo actual y el trol (si lo hay) a su patrulla. Las llamas ya
## encendidas se conservan: se reinicia el intento, no el progreso.
func _reiniciar_mision() -> void:
	if estado != "JUEGO":
		return
	var spawn: Vector3 = _defs[mundo_actual]["spawn"]
	_jugador.teletransportar(origen(mundo_actual) + spawn, 0.0)
	if _troll and mundo_actual == 4:
		_troll.reiniciar()
	_hud.aviso("Misión reiniciada: de vuelta a la entrada")

## «Salir al menú» del menú de pausa: se vuelve a la aldea y al menú,
## conservando las llamas encendidas.
func _volver_al_menu() -> void:
	estado = "MENU"
	_jugador.activo = false
	if _troll:
		_troll.activo = false
	_activar_mundo(1, false)
	_jugador.teletransportar(origen(1) + (_defs[1]["spawn"] as Vector3), 0.0)
	_hud.set_modo_juego(false)
	_hud.mostrar_menu("My Friend Ñiomo")

# ------------------------------------------------------------- flecha guía
## BFS sobre el grafo real de puertas (el hub conecta con todos; hay
## atajos 3↔7 y 4↔6): devuelve el mundo al que hay que viajar primero
## para llegar de `desde` a `hasta`.
func _siguiente_mundo(desde: int, hasta: int) -> int:
	if desde == hasta:
		return desde
	var prev := {desde: -1}
	var cola: Array = [desde]
	while not cola.is_empty():
		var w: int = int(cola.pop_front())
		for p_def in _defs[w]["puertas"]:
			var d := int(p_def["destino"])
			if prev.has(d):
				continue
			prev[d] = w
			if d == hasta:
				var paso := d
				while int(prev[paso]) != desde:
					paso = int(prev[paso])
				return paso
			cola.append(d)
	return desde

## Cada frame en juego: la flecha del HUD apunta (en pantalla, vía la
## proyección de la cámara) a la llama de la misión si está en este
## mundo, o a la puerta del siguiente salto del BFS si hay que viajar.
## De paso fija el brillo del botón ACCIÓN junto a la llama local.
func _actualizar_flecha() -> void:
	if estado != "JUEGO":
		if _hud.flecha_visible:
			_hud.set_flecha(false, 0.0, 0.0)
		_hud.accion_brillo = false
		return
	var f: Dictionary = _faroles[mundo_actual]
	var pos_f: Vector3 = origen(mundo_actual) + (f["pos"] as Vector3)
	_hud.accion_brillo = not bool(f["encendido"]) \
		and _jugador.global_position.distance_to(pos_f) <= 2.8
	var m := _mision_actual()
	if m == 0:
		if _hud.flecha_visible:
			_hud.set_flecha(false, 0.0, 0.0)
		return
	var objetivo: Vector3
	if m == mundo_actual:
		objetivo = pos_f
	else:
		var sig := _siguiente_mundo(mundo_actual, m)
		objetivo = Vector3.ZERO
		for p_def in _defs[mundo_actual]["puertas"]:
			if int(p_def["destino"]) == sig:
				objetivo = origen(mundo_actual) + (p_def["pos"] as Vector3)
				break
	var ps := _camara.unproject_position(_jugador.global_position + Vector3(0, 1.0, 0))
	var ts := _camara.unproject_position(objetivo)
	var d := ts - ps
	if d.length() < 4.0:
		return  # objetivo casi encima de Ñiomo: se conserva el ángulo
	_hud.set_flecha(true, d.angle(), _jugador.global_position.distance_to(objetivo))

# ------------------------------------------------------------------ trol
func _on_atrapado() -> void:
	if _sin_atrapar > 0.0 or mundo_actual != 4:
		return
	_sin_atrapar = 3.0
	_sacudida = 0.55
	if _hud.vibracion:
		Input.vibrate_handheld(140)
	_hud.aviso("¡El trol te ha atrapado! (sin daño) De vuelta a la entrada")
	_jugador.teletransportar(origen(4) + Vector3(-3, 0.1, 11.4), 0.0)

# ------------------------------------------------- v1.2: hostigadores
## Tono de la casa (como el trol): un bicho que alcanza a Ñiomo NO le
## hace daño — susto, sacudida y de vuelta a la entrada de SU mundo,
## sin perder ni una llama. La bandada se reagrupa sola (Hostigadores).
const AVISOS_HOSTIGADOR := {
	5: "¡Los cuervos te han alcanzado! (sin daño) De vuelta a la entrada",
	6: "¡Las ardillas te han alcanzado! (sin daño) De vuelta a la entrada",
	7: "¡Los saltamontes te han alcanzado! (sin daño) De vuelta a la entrada",
}

func _on_hostigado(id: int) -> void:
	if _sin_atrapar > 0.0 or mundo_actual != id or estado != "JUEGO" or _en_cine:
		return
	_sin_atrapar = 3.0
	_sacudida = 0.55
	if _hud.vibracion:
		Input.vibrate_handheld(140)
	_hud.aviso(AVISOS_HOSTIGADOR[id])
	_jugador.teletransportar(origen(id) + (_defs[id]["spawn"] as Vector3), 0.0)

# ------------------------------------------- v1.2: la Sombra y el cine
## La Sombra ha tocado a Ñiomo: MUERE. Cinemática de transformación y
## el mundo 10 vuelve a empezar (las llamas conseguidas se conservan).
func _on_sombra_tocado() -> void:
	if _en_cine or estado != "JUEGO" or mundo_actual != 10:
		return
	if _sombra:
		_sombra.activo = false
	_sacudida = 0.7
	if _hud.vibracion:
		Input.vibrate_handheld(220)
	_iniciar_cine("muerte")

## Máquina de cinemáticas (lienzo 2D sobre el mundo, como la intro):
## «muerte» — el rostro de Ñiomo se acerca a la pantalla entre efectos
## rápidos; la transformación nace en la MANO y el negro SUBE hasta la
## cara; abre la boca y los ojos se blanquean; queda la Sombra.
## «victoria» — Ñiomo llega CORRIENDO, enciende la antorcha, la LUZ se
## extiende y el Ñiomo Sombra se PULVERIZA en humo visible; después,
## los CRÉDITOS suben hacia arriba y se celebra la victoria.
## Dirección exacta de Darrin (2026-12-08 09:46). Presupuesto suelo:
## un puñado de sprites 2D, cero cuerpos físicos.
func _iniciar_cine(modo: String) -> void:
	_en_cine = true
	_cine_modo = modo
	_cine_t = 0.0
	_jugador.activo = false
	_construir_cine()

func _sprite_cine(tex: String, pos: Vector2, escala: float) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = load(tex) as Texture2D
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.position = pos
	sp.scale = Vector2.ONE * escala
	_cine_capa.add_child(sp)
	return sp

func _construir_cine() -> void:
	_destruir_cine()
	_cine_capa = CanvasLayer.new()
	_cine_capa.layer = 40
	add_child(_cine_capa)
	_cine_fondo = ColorRect.new()
	_cine_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cine_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cine_capa.add_child(_cine_fondo)
	_cine_humos = []
	if _cine_modo == "muerte":
		_cine_fondo.color = Color(0.02, 0.02, 0.05, 0.0)
		_cine_cara = _sprite_cine(CINE_TEX["niomo"], Vector2(640, 380), 0.55)
		_cine_cara.modulate.a = 0.0
		_cine_mano = _sprite_cine(CINE_TEX["mano"], Vector2(640, 900), 1.1)
		_cine_mano.modulate.a = 0.0
		# zarcillos de humo negro que rodean el rostro (efectos rápidos)
		for i in range(7):
			var h := _sprite_cine(CINE_TEX["humo"], Vector2(640, 380), 1.4)
			h.modulate = Color(0.05, 0.04, 0.1, 0.0)
			h.set_meta("angulo", TAU * float(i) / 7.0)
			_cine_humos.append(h)
		_cine_texto = _etiqueta_cine("LA SOMBRA TE HA ALCANZADO", 40, 620)
	elif _cine_modo == "victoria":
		_cine_fondo.color = Color(0.03, 0.04, 0.09, 0.0)
		# Ñiomo corriendo (los frames laterales del propio juego)
		_cine_corredor = AnimatedSprite2D.new()
		var sf := SpriteFrames.new()
		sf.add_animation("correr")
		sf.set_animation_speed("correr", 9.0)
		sf.set_animation_loop("correr", true)
		for r in ["res://textures/char_side_1.png", "res://textures/char_side_0.png",
				"res://textures/char_side_2.png", "res://textures/char_side_0.png"]:
			sf.add_frame("correr", load(r))
		_cine_corredor.sprite_frames = sf
		_cine_corredor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_cine_corredor.position = Vector2(-90, 560)
		_cine_corredor.scale = Vector2.ONE * 3.4
		_cine_capa.add_child(_cine_corredor)
		_cine_corredor.play("correr")
		# la luz que se extiende: un sol suave que crece desde la antorcha
		_cine_luz = _sprite_cine(CINE_TEX["punto"], Vector2(640, 330), 0.1)
		_cine_luz.modulate = Color(1.0, 0.8, 0.45, 0.0)
		# el rostro sereno de Ñiomo a la luz de la antorcha
		_cine_cara = _sprite_cine(CINE_TEX["luz"], Vector2(640, 330), 0.8)
		_cine_cara.modulate.a = 0.0
		# el Ñiomo Sombra, a la derecha, esperando su humo
		_cine_cara_sombra = _sprite_cine(CINE_TEX["sombra"], Vector2(1010, 330), 0.62)
		_cine_cara_sombra.modulate.a = 0.0
		# el HUMO de la pulverización: 14 bocanadas que crecen y se disipan
		for i in range(14):
			var h := _sprite_cine(CINE_TEX["humo"], Vector2(1010, 330), 0.8)
			h.modulate = Color(0.75, 0.73, 0.8, 0.0)
			h.set_meta("angulo", TAU * float(i) / 14.0)
			h.set_meta("radio", 30.0 + 26.0 * float(i % 4))
			_cine_humos.append(h)
		_cine_texto = _etiqueta_cine("¡LA LUZ VENCE A LA SOMBRA!", 40, 640)

func _etiqueta_cine(texto: String, tam: int, y: float) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", Color(1.0, 0.96, 0.85, 0.0))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.offset_top = y
	l.offset_bottom = y + 60.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cine_capa.add_child(l)
	return l

func _destruir_cine() -> void:
	if _cine_capa:
		_cine_capa.queue_free()
	_cine_capa = null
	_cine_fondo = null
	_cine_cara = null
	_cine_mano = null
	_cine_corredor = null
	_cine_luz = null
	_cine_cara_sombra = null
	_cine_texto = null
	_creditos_caja = null
	_cine_humos = []

func _actualizar_cine(delta: float) -> void:
	if not _en_cine or _cine_capa == null:
		return
	_cine_t += delta
	var t := _cine_t
	match _cine_modo:
		"muerte":
			_cine_fondo.color.a = minf(0.94, t * 1.6)
			if t < 3.4:
				# el rostro se acerca a la pantalla, cada vez más grande
				var p := clampf(t / 3.4, 0.0, 1.0)
				_cine_cara.scale = Vector2.ONE * lerpf(0.55, 1.5, p * p)
				_cine_cara.modulate.a = minf(1.0, t * 2.2)
				_cine_cara.position = Vector2(640 + sin(t * 31.0) * 3.0 * p,
					380 + cos(t * 27.0) * 2.5 * p)
				# la cara cambia según sube el negro (0,55 → 0,85 → sombra)
				var tex := "niomo"
				if t >= 2.55:
					tex = "sombra"
				elif t >= 1.95:
					tex = "boca"
				elif t >= 1.25:
					tex = "subiendo"
				var ruta: String = CINE_TEX[tex]
				if (_cine_cara.texture as Texture2D).resource_path != ruta:
					_cine_cara.texture = load(ruta)
				# LA MANO: sube desde abajo moviéndose, el negro nace en ella
				if t >= 0.55 and t < 2.2:
					var pm := clampf((t - 0.55) / 0.8, 0.0, 1.0)
					_cine_mano.modulate.a = sin(pm * PI) * 0.98
					_cine_mano.position = Vector2(640 + sin(t * 9.0) * 26.0,
						lerpf(905.0, 655.0, pm))
					_cine_mano.rotation = sin(t * 7.0) * 0.16
				else:
					_cine_mano.modulate.a = 0.0
				# efectos rápidos: zarcillos girando en torno al rostro
				for i in range(_cine_humos.size()):
					var h := _cine_humos[i] as Sprite2D
					var a: float = float(h.get_meta("angulo")) + t * 3.4
					var r := 215.0 - 60.0 * p
					h.position = Vector2(640 + cos(a) * r, 380 + sin(a) * r * 0.82)
					h.modulate.a = 0.5 * sin(minf(1.0, t / 3.0) * PI)
					h.rotation = a
				_cine_texto.add_theme_color_override("font_color",
					Color(1.0, 0.96, 0.85, clampf((t - 2.2) / 0.6, 0.0, 1.0)))
			elif t < 4.1:
				_cine_fondo.color.a = minf(1.0, 0.94 + (t - 3.4) * 0.4)
				_cine_cara.modulate.a = maxf(0.0, 1.0 - (t - 3.4) * 1.6)
				_cine_texto.add_theme_color_override("font_color",
					Color(1.0, 0.96, 0.85, maxf(0.0, 1.0 - (t - 3.4) * 1.6)))
			else:
				_terminar_cine_muerte()
		"victoria":
			_cine_fondo.color.a = minf(0.92, t * 1.5)
			if t < 1.5:
				# Ñiomo llega CORRIENDO desde la izquierda y se detiene
				var p := clampf(t / 1.5, 0.0, 1.0)
				var e := 1.0 - pow(1.0 - p, 3.0)
				_cine_corredor.position.x = lerpf(-90.0, 400.0, e)
				if p >= 1.0:
					_cine_corredor.stop()
					_cine_corredor.frame = 1
			elif t < 5.4:
				var tv := t - 1.5
				# enciende la antorcha: el rostro se ilumina…
				_cine_cara.modulate.a = minf(1.0, tv * 1.8)
				# …la LUZ SE EXTIENDE en un círculo que lo cubre todo…
				var pl := clampf(tv / 2.2, 0.0, 1.0)
				_cine_luz.scale = Vector2.ONE * lerpf(0.1, 26.0, pl * pl)
				_cine_luz.modulate.a = 0.55 * sin(minf(1.0, pl) * PI * 0.5)
				# …y la Sombra aparece solo para PULVERIZARSE en humo
				if tv < 0.7:
					_cine_cara_sombra.modulate.a = tv / 0.7 * 0.95
				else:
					var ph := clampf((tv - 0.7) / 2.4, 0.0, 1.0)
					_cine_cara_sombra.modulate.a = 0.95 * (1.0 - ph)
					_cine_cara_sombra.scale = Vector2.ONE * lerpf(0.62, 0.3, ph)
					_cine_cara_sombra.position.y = 330.0 - 60.0 * ph
					for i in range(_cine_humos.size()):
						var h := _cine_humos[i] as Sprite2D
						var a: float = float(h.get_meta("angulo"))
						var r: float = float(h.get_meta("radio")) * (0.4 + ph * 1.7)
						h.position = Vector2(1010 + cos(a) * r,
							330 + sin(a) * r * 0.8 - 120.0 * ph)
						h.scale = Vector2.ONE * (0.8 + ph * 2.6)
						h.modulate.a = 0.85 * sin(ph * PI)
						h.rotation = a + ph * 1.5
				_cine_texto.add_theme_color_override("font_color",
					Color(1.0, 0.96, 0.85, clampf((tv - 1.2) / 0.8, 0.0, 1.0)))
			else:
				_iniciar_creditos()
		"creditos":
			# los créditos suben hacia arriba, como mandó Darrin
			_creditos_y -= delta * 62.0
			_creditos_caja.position.y = _creditos_y
			if _creditos_y < -1150.0 or t > 26.0:
				_terminar_creditos()

## Fin de la cinemática de muerte: el mundo 10 vuelve a empezar con
## Ñiomo en su entrada y la Sombra en su rincón. Sin perder llamas.
func _terminar_cine_muerte() -> void:
	_destruir_cine()
	_cine_modo = ""
	_en_cine = false
	_jugador.teletransportar(origen(10) + (_defs[10]["spawn"] as Vector3), 0.0)
	if _sombra:
		_sombra.reiniciar()
		_sombra.activo = true
	_jugador.activo = true
	_hud.aviso("La Sombra te ha transformado… el Acantilado vuelve a empezar")

func _iniciar_creditos() -> void:
	_destruir_cine()
	_cine_modo = "creditos"
	_cine_t = 0.0
	_creditos_y = 760.0
	_cine_capa = CanvasLayer.new()
	_cine_capa.layer = 41
	add_child(_cine_capa)
	_cine_fondo = ColorRect.new()
	_cine_fondo.color = Color(0.02, 0.02, 0.05, 1.0)
	_cine_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cine_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cine_capa.add_child(_cine_fondo)
	_creditos_caja = VBoxContainer.new()
	_creditos_caja.set_anchors_preset(Control.PRESET_FULL_RECT)
	_creditos_caja.alignment = BoxContainer.ALIGNMENT_BEGIN
	_creditos_caja.add_theme_constant_override("separation", 34)
	_creditos_caja.position.y = _creditos_y
	_cine_capa.add_child(_creditos_caja)
	var lineas := [
		["MY FRIEND ÑIOMO", 54, Color(1.0, 0.9, 0.6)],
		["", 20, Color.WHITE],
		["Diez mundos · Diez llamas · Una luz que vence", 26, Color(0.92, 0.9, 0.85)],
		["", 20, Color.WHITE],
		["Creado por Darrin Rojas", 44, Color(1.0, 0.85, 0.45)],
		["Ministerio Tiempo de Avivamiento", 26, Color(0.92, 0.9, 0.85)],
		["", 20, Color.WHITE],
		["Un juego hecho con Godot, a código puro", 24, Color(0.8, 0.8, 0.85)],
		["Equipo de producción: la casa de Muse", 24, Color(0.8, 0.8, 0.85)],
		["", 20, Color.WHITE],
		["«Lámpara es a mis pies tu palabra,", 28, Color(1.0, 0.96, 0.85)],
		["y lumbrera a mi camino.»", 28, Color(1.0, 0.96, 0.85)],
		["— Salmo 119:105", 24, Color(0.85, 0.83, 0.78)],
		["", 20, Color.WHITE],
		["GRACIAS POR JUGAR", 34, Color(1.0, 0.9, 0.6)],
	]
	for datos in lineas:
		var l := Label.new()
		l.text = String(datos[0])
		l.add_theme_font_size_override("font_size", int(datos[1]))
		l.add_theme_color_override("font_color", datos[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_creditos_caja.add_child(l)

func _terminar_creditos() -> void:
	_destruir_cine()
	_cine_modo = ""
	_en_cine = false
	_jugador.activo = true
	# la celebración de la casa: luciérnagas, llamas y pantalla de victoria
	_victoria()

## Tocar la pantalla durante los créditos los cierra (en las
## cinemáticas no se interrumpe: son cortas y son el corazón del final).
func _saltar_creditos() -> void:
	if _en_cine and _cine_modo == "creditos":
		_terminar_creditos()

# -------------------------------------------------------------- oclusión
## Transparencia por oclusión: lo que se interponga entre la cámara y Ñiomo
## se diluye para que el jugador se vea SIEMPRE.
func _raiz_prop(colisionador: Object) -> Node:
	var n := colisionador as Node
	if n == null:
		return null
	var ctor: Node = _constructores[mundo_actual]
	var raiz: Node = n
	while raiz.get_parent() != null and raiz.get_parent() != ctor and raiz.get_parent() != self:
		raiz = raiz.get_parent()
	# si subió hasta la raíz del mundo (p. ej. el cuerpo del trol), se diluye
	# solo el nodo tocado, nunca el mundo entero
	if _raices.values().has(raiz):
		return n
	return raiz

func _material_de(mi: MeshInstance3D) -> Material:
	var m := mi.get_surface_override_material(0)
	if m != null:
		return m
	if mi.mesh != null:
		return mi.mesh.surface_get_material(0)
	return null

func _actualizar_oclusion(delta: float) -> void:
	var desde := _camara.global_position
	var hasta := _jugador.global_position + Vector3(0, 0.55, 0)
	var dir := (hasta - desde)
	var largo := dir.length()
	dir = dir / largo
	var space := get_world_3d().direct_space_state
	var tocados := {}
	var cursor := desde
	for i in range(4):
		var q := PhysicsRayQueryParameters3D.create(cursor, hasta)
		q.collision_mask = 1
		q.collide_with_areas = false
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		# v1.2.1: los PERSONAJES no se diluyen — solo el escenario. La
		# v1.2 diluía también al trol: duplicaba sus ~20 materiales la
		# primera vez que cruzaba la línea cámara→Ñiomo (en plena
		# primera persecución) y lo pasaba a la capa transparente.
		if hit["collider"] is CharacterBody3D:
			cursor = (hit["position"] as Vector3) + dir * 0.3
			if cursor.distance_to(desde) > largo:
				break
			continue
		var prop := _raiz_prop(hit["collider"])
		if prop != null and prop != _jugador:
			tocados[prop] = true
		cursor = (hit["position"] as Vector3) + dir * 0.3
		if cursor.distance_to(desde) > largo:
			break
	# crear/actualizar entradas
	for prop in tocados.keys():
		if not _oclusores.has(prop):
			var mats := {}
			var pila: Array = [prop]
			while not pila.is_empty():
				var n: Node = pila.pop_back()
				if n is MeshInstance3D:
					var mi := n as MeshInstance3D
					var base_mat := _material_de(mi)
					if base_mat != null:
						var dup := base_mat.duplicate() as Material
						if dup is StandardMaterial3D:
							(dup as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
						mats[mi] = [mi.material_override, dup, base_mat.albedo_color.a if base_mat is StandardMaterial3D else 1.0]
						mi.material_override = dup
				for h in n.get_children():
					pila.append(h)
			if not mats.is_empty():
				_oclusores[prop] = {"alpha": 1.0, "mats": mats}
	for prop in _oclusores.keys():
		var e: Dictionary = _oclusores[prop]
		var meta := 0.16 if tocados.has(prop) else 1.0
		e["alpha"] = move_toward(float(e["alpha"]), meta, delta * 3.0)
		for mi in (e["mats"] as Dictionary).keys():
			var datos: Array = e["mats"][mi]
			var dup := datos[1] as StandardMaterial3D
			if dup != null:
				dup.albedo_color.a = float(datos[2]) * float(e["alpha"])
		if meta >= 1.0 and float(e["alpha"]) >= 0.99:
			for mi in (e["mats"] as Dictionary).keys():
				(mi as MeshInstance3D).material_override = e["mats"][mi][0]
			_oclusores.erase(prop)

func oclusion_activa() -> bool:
	for prop in _oclusores.keys():
		if float((_oclusores[prop] as Dictionary)["alpha"]) < 0.6:
			return true
	return false

# ------------------------------------------------------------------ bucle
# ------------------------------------------------- calidad (v1.2)
## Arranque seguro para gama baja: solo una GPU claramente fuerte pasa
## a ALTA; Mali-G52 (la clase objetivo), PowerVR, Adreno de entrada,
## nombre vacío o desconocido → FLUIDA. El jugador puede subir a ALTA
## a mano desde Opciones/Pausa cuando quiera.
func _nombre_gpu() -> String:
	if RenderingServer.has_method("get_video_adapter_name"):
		return RenderingServer.get_video_adapter_name()
	return ""

func _es_suelo_bajo() -> bool:
	var gpu := _nombre_gpu()
	return gpu.contains("PowerVR") or gpu.contains("GE8320") or gpu == ""

func _calidad_detectada() -> String:
	# v1.2.1: TRES niveles según el teléfono (orden de Darrin, 11:56).
	# El dispositivo suelo (PowerVR GE8320 / GPU desconocida: Tecno
	# Spark Go 2023 y su clase) arranca en BAJA — el nivel de emergencia
	# fluida —; una GPU claramente fuerte arranca en ALTA; todo lo demás
	# (Mali-G52 del Redmi 14C, Adreno medios, etc.) arranca en FLUIDA.
	# El jugador puede cambiarlo a mano en OPCIONES/PAUSA.
	if _es_suelo_bajo():
		return "BAJA"
	var gpu := _nombre_gpu()
	for fuerte in ["Mali-G7", "Mali-G9", "Adreno 7", "Adreno 8", "Apple",
			"GeForce", "Radeon", "Iris"]:
		if gpu.contains(fuerte):
			return "ALTA"
	return "FLUIDA"

## El glow (el postproceso más caro en Mali) vive en FLUIDA y ALTA;
## en BAJA — el nivel de emergencia — se apaga, y la red FPS puede
## apagarlo también como último escalón en los otros niveles.
func _aplicar_glow() -> void:
	if _we != null and _we.environment != null:
		_we.environment.glow_enabled = calidad != "BAJA" and nivel_seguridad_fps < 3

func aplicar_calidad(nombre: String) -> void:
	calidad = nombre
	# cambiar de nivel reinicia la red de seguridad: parte de cero
	# bajo el nuevo presupuesto y vuelve a escalar solo si hace falta.
	nivel_seguridad_fps = 0
	match nombre:
		"ALTA":
			_perfil_mult = 1.0
			get_viewport().msaa_3d = Viewport.MSAA_2X
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
		"BAJA":
			_perfil_mult = 0.30 if _suelo_bajo else 0.35
			get_viewport().msaa_3d = Viewport.MSAA_DISABLED
			RenderingServer.directional_shadow_atlas_set_size(512, true)
		_: # FLUIDA
			_perfil_mult = 0.6
			get_viewport().msaa_3d = Viewport.MSAA_2X
			RenderingServer.directional_shadow_atlas_set_size(1024, true)
	_aplicar_glow()
	_refrescar_escala()
	_aplicar_mult_particulas()
	if _hud != null and _hud.calidad != nombre:
		_hud.calidad = nombre
	if _hud != null:
		_hud.refrescar_calidad()

func _refrescar_escala() -> void:
	var base := 0.85
	match calidad:
		"FLUIDA":
			base = 0.70
		"BAJA":
			base = 0.55 if _suelo_bajo else 0.60
	if nivel_seguridad_fps >= 2:
		base = maxf(0.5, base - 0.1)
	get_viewport().scaling_3d_scale = base

func _mult_clima() -> float:
	return _perfil_mult * (0.65 if nivel_seguridad_fps >= 1 else 1.0)

func _mult_viento() -> float:
	return _perfil_mult * (0.45 if nivel_seguridad_fps >= 1 else 1.0)

func _mult_chispas() -> float:
	return _perfil_mult * (0.46 if nivel_seguridad_fps >= 2 else 1.0)

func _escalar_emisor(p: GPUParticles3D, mult: float) -> void:
	if not p.has_meta("amount_base"):
		p.set_meta("amount_base", p.amount)
	p.amount = maxi(1, int(round(float(p.get_meta("amount_base")) * mult)))

func _aplicar_mult_particulas() -> void:
	# v1.2.1 (endurecimiento del mundo 4): SOLO se toca el mundo ACTIVO.
	# La v1.2 recorría los 10 mundos y las 22 puertas en cada escalón
	# de la red FPS: fijar `amount` en un GPUParticles3D realoja su
	# búfer y lo reinicia, y hacerlo ×20 en el peor momento (cuando el
	# teléfono ya va justo) era una ráfaga de trabajo inútil — los
	# mundos inactivos ni se ven ni procesan. Al entrar en un mundo,
	# _activar_mundo reaplica los multiplicadores vigentes en él.
	if _climas.has(mundo_actual):
		for hijo in (_climas[mundo_actual] as Node).get_children():
			if hijo is GPUParticles3D:
				_escalar_emisor(hijo, _mult_clima())
	if mundo_actual == 1 and _luciernagas_hub != null:
		for hijo in _luciernagas_hub.get_children():
			if hijo is GPUParticles3D:
				_escalar_emisor(hijo, _mult_clima())
	if _vientos.has(mundo_actual):
		_escalar_emisor(_vientos[mundo_actual], _mult_viento())
	if _puertas.has(mundo_actual):
		for p in _puertas[mundo_actual]:
			(p as Puerta).mult_chispas = _mult_chispas()
			(p as Puerta).refrescar_chispas()

func _aplicar_nivel_seguridad() -> void:
	# escalón 1: partículas (clima ×0.7, viento ×0.5 sobre el perfil)
	# escalón 2: + escala −0.1 y chispas de portal ×0.46
	# escalón 3: + glow apagado (último recurso; queda registrado aquí)
	_aplicar_mult_particulas()
	_refrescar_escala()
	_aplicar_glow()

func _medir_fps(delta: float) -> void:
	if not red_fps_activa or _reloj < 5.0:
		return
	_fps_ema_ms = lerpf(_fps_ema_ms, delta * 1000.0, 0.04)
	_fps_eval_t += delta
	if _fps_eval_t >= 2.0:
		_fps_eval_t = 0.0
		# gama baja: se suelta carga PRONTO (bajo 50 FPS sostenidos;
		# en el dispositivo suelo o en nivel BAJA, bajo 55 FPS)
		var umbral := 18.2 if (_suelo_bajo or calidad == "BAJA") else 20.0
		if _fps_ema_ms > umbral and nivel_seguridad_fps < 3:
			nivel_seguridad_fps += 1
			_aplicar_nivel_seguridad()

func _process(delta: float) -> void:
	_reloj += delta
	_medir_fps(delta)
	RenderingServer.global_shader_parameter_set("reloj_clima", _reloj)
	# viento con ráfagas (patrón Maujoe, MIT): la fuerza «respira»
	var fuerza := clampf(0.62 + 0.5 * sin(_reloj * 0.5) * sin(_reloj * 0.171 + 2.0), 0.15, 1.25)
	RenderingServer.global_shader_parameter_set("viento", fuerza)
	# botones de acción del HUD (toque real o ratón) y tecla E
	if estado == "JUEGO" and not _en_cine:
		if _hud.salto_pedido:
			_hud.salto_pedido = false
			_jugador.saltar()
		if _hud.accion_pedida:
			_hud.accion_pedida = false
			_interactuar()
		var e_ahora := Input.is_key_pressed(KEY_E)
		if e_ahora and not _e_prev:
			_interactuar()
		_e_prev = e_ahora
	# flecha guía de misión + brillo del botón ACCIÓN
	_actualizar_flecha()
	# ráfagas viajeras: cada ~16 s un frente cruza el mundo de oeste a este
	_rafaga_t += delta
	var ciclo := fmod(_rafaga_t, 16.0)
	var fuerza_r := 0.0
	var frente_local := -9999.0
	if ciclo >= 2.0 and ciclo <= 9.0:
		var pr := (ciclo - 2.0) / 7.0
		frente_local = lerpf(-30.0, 30.0, pr)
		fuerza_r = sin(pr * PI)
	RenderingServer.global_shader_parameter_set("rafaga_x", origen(mundo_actual).x + frente_local)
	RenderingServer.global_shader_parameter_set("rafaga", fuerza_r)
	if _viento_mat != null:
		var cerca := exp(-pow(frente_local / 9.0, 2.0)) * fuerza_r
		_viento_mat.initial_velocity_min = 1.4 + 5.5 * cerca
		_viento_mat.initial_velocity_max = 3.0 + 6.5 * cerca
		(_vientos[mundo_actual] as GPUParticles3D).amount_ratio = 0.25 + 0.75 * cerca
	if _sin_puertas > 0.0:
		_sin_puertas -= delta
	# Si el jugador sigue pisando una puerta ABIERTA y el cooldown ya bajó,
	# se entra solo: así un aviso de puerta cerrada vecina no traga la entrada.
	if _puerta_cerca != null and _sin_puertas <= 0.0 and estado == "JUEGO" \
			and not _transicion and not _en_cine and desbloqueado(_puerta_cerca.destino):
		_on_puerta(_jugador, _puerta_cerca)
	_audio_adaptativo(delta)
	_actualizar_intro(delta)
	_actualizar_cine(delta)
	# balanceo de copas y ropa del mundo activo
	for mi in _copas.get(mundo_actual, []):
		var m := mi as MeshInstance3D
		var f: float = m.get_meta("fase")
		m.rotation.z = float(m.get_meta("rz0")) + sin(_reloj * 1.35 + f) * 0.022 * fuerza
		m.rotation.x = float(m.get_meta("rx0")) + cos(_reloj * 1.1 + f * 1.3) * 0.014 * fuerza
	for mi in _ropas:
		if mundo_actual == 1:
			var m := mi as MeshInstance3D
			if not m.has_meta("rz0"):
				m.set_meta("rz0", m.rotation.x)
				m.set_meta("fase", m.global_position.x)
			m.rotation.x = float(m.get_meta("rz0")) + sin(_reloj * 2.0 + float(m.get_meta("fase"))) * 0.09 * fuerza
	# puertas con pulso
	for p in _puertas.get(mundo_actual, []):
		(p as Puerta).pulso(_reloj)
	# agua en movimiento (offset de la espuma)
	for m in _aguas.get(mundo_actual, []):
		(m as StandardMaterial3D).uv1_offset.x = fmod(_reloj * 0.03, 1.0)
		(m as StandardMaterial3D).uv1_offset.y = fmod(_reloj * 0.011, 1.0)
	# cámara y entrada
	if estado == "MENU":
		_camara.menu_pos(_reloj)
	else:
		_camara.seguir(_jugador.global_position, delta)
		if _sacudida > 0.0:
			_sacudida -= delta
			_camara.global_position += Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), 0) * _sacudida * 0.3
		if estado == "JUEGO":
			var e: Vector2 = _hud.palanca.valor
			var teclas := Vector2(
				(1.0 if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT) else 0.0) -
				(1.0 if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT) else 0.0),
				(1.0 if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN) else 0.0) -
				(1.0 if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP) else 0.0))
			e += teclas
			_jugador.entrada = e.limit_length(1.0)
			_jugador.corriendo = _hud.corriendo or Input.is_physical_key_pressed(KEY_SHIFT)

func _physics_process(delta: float) -> void:
	if _sin_atrapar > 0.0:
		_sin_atrapar -= delta
	if estado != "JUEGO":
		return
	# ¿Ñiomo está metido en un árbol hueco? (mundo 4)
	if mundo_actual == 4 and not _escondites.is_empty():
		var dentro := false
		for e in _escondites:
			if _jugador.global_position.distance_to(e as Vector3) < 1.35:
				dentro = true
				break
		_jugador.escondido = dentro
	elif _jugador.escondido:
		_jugador.escondido = false
	_actualizar_oclusion(delta)

# ------------------------------------------------------------------ API de captura/demo
## Salto instantáneo de mundo para capturas, demo y autotest.
func fijar_mundo(id: int, pos_local: Vector3) -> void:
	_activar_mundo(id)
	_jugador.teletransportar(origen(id) + pos_local, 0.0)
	_camara.global_position = _jugador.global_position + Vector3(0, 7.4, 9.8)
	_camara.look_at(_jugador.global_position + Vector3(0, 0.3, -1.6), Vector3.UP)

func encender_farol_debug(id: int) -> void:
	var f: Dictionary = _faroles[id]
	if f["encendido"]:
		return
	f["encendido"] = true
	(f["luz"] as MeshInstance3D).material_override = (_constructores[id] as Constructor).mat_farol_luz
	(f["omni"] as OmniLight3D).light_energy = 2.4
	llamas += 1
	_hud.set_llamas(llamas, MUNDOS)
	_actualizar_mision()
	# v1.2: la depuración produce el mismo mundo que el juego real:
	# hostigadores calmos/dispersos y la Sombra disipada con su luz.
	if _hostigadores.has(id):
		var h := _hostigadores[id] as Hostigadores
		if h.modo == "vuelo":
			h.dispersar()
		else:
			h.calmar()
	if id == 10 and _sombra:
		_sombra.activo = false
		_sombra.disipar()
	if llamas >= MUNDOS:
		_victoria()

## Partículas que el viento arrastra por el mundo (hojas, nieve, arena,
## polen o lluvia según el clima): su velocidad y cantidad suben cuando
## el frente de la ráfaga cruza el centro del mundo.
func _crear_viento(def: Dictionary) -> GPUParticles3D:
	var clima: String = def["clima"]
	var tex_nombre := "hoja"
	var tinte := Color(0.62, 0.86, 0.45, 0.9)
	match clima:
		"lluvia":
			tex_nombre = "rain"
			tinte = Color(0.8, 0.88, 1.0, 0.45)
		"nieve":
			tex_nombre = "punto"
			tinte = Color(1, 1, 1, 0.9)
		"hojas":
			tex_nombre = "hoja"
			tinte = Color(1.0, 0.62, 0.25, 0.95)
		"luciernagas":
			tex_nombre = "punto"
			tinte = Color(0.85, 1.0, 0.55, 0.8)
		_:
			if int(def["id"]) == 5:
				tex_nombre = "punto"
				tinte = Color(0.93, 0.79, 0.52, 0.75)
			elif int(def["id"]) == 6:
				tex_nombre = "punto"
				tinte = Color(0.9, 0.9, 0.95, 0.5)
			elif int(def["id"]) == 10:
				tex_nombre = "punto"
				tinte = Color(0.95, 0.9, 0.8, 0.6)
	var p := GPUParticles3D.new()
	p.name = "Viento"
	p.amount = 110
	p.lifetime = 4.5
	p.preprocess = 4.5
	p.local_coords = true
	p.position = Vector3(0, 2.2, 0)
	p.custom_aabb = AABB(Vector3(-30, -6, -24), Vector3(60, 14, 48))
	p.amount_ratio = 0.3
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(23, 2.5, 16)
	mat.direction = Vector3(1, 0.1, 0)
	mat.spread = 16.0
	mat.gravity = Vector3(0, -0.06, 0)
	mat.initial_velocity_min = 1.4
	mat.initial_velocity_max = 3.0
	mat.scale_min = 0.7
	mat.scale_max = 1.3
	p.process_material = mat
	var quad := QuadMesh.new()
	quad.size = Vector2(0.26, 0.26)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.albedo_texture = load("res://textures/%s.png" % tex_nombre) as Texture2D
	qm.albedo_color = tinte
	quad.material = qm
	p.draw_pass_1 = quad
	return p

## Intro animada del logo (espíritu Pixar, ejecución propia y a código):
## Ñiomo entra corriendo y se acerca MUCHO a la pantalla, se inclina y
## toca el cristal (toc-toc con sonido de vidrio y onda en el punto),
## vuelve corriendo a su sitio y las letras de «ÑIOMO» caen rebotando
## una a una hasta componer el logo, que se asienta con el logo pintado.
## Se salta con un toque.
var _splash_activa := false
var _splash_t := 0.0
var _splash_capa: CanvasLayer
var _sp_niomo: Sprite2D
var _sp_frames: Array = []
var _sp_letras: Array = []
var _sp_slots: Array = []
var _sp_linea: Sprite2D
var _sp_gorro: Sprite2D
var _sp_gorro_y := 0.0
var _sp_orejas: Array = []
var _sp_logo: Sprite2D
var _sp_credito: Label
var _sp_anillos: Array = []
var _sp_toc: AudioStreamPlayer
var _sp_taps := [1.5, 1.76, 2.24]
var _sp_tap_i := 0
const SP_E := 0.78

func _splash() -> void:
	_hud.ocultar_menu()
	_splash_t = 0.0
	_sp_tap_i = 0
	_splash_capa = CanvasLayer.new()
	_splash_capa.layer = 30
	add_child(_splash_capa)
	var fondo := ColorRect.new()
	fondo.color = Color(0.05, 0.09, 0.05, 1.0)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.name = "Fondo"
	_splash_capa.add_child(fondo)
	# crédito de autor en la esquina inferior izquierda (orden de Darrin);
	# se desvanece con la propia intro al salir hacia el menú
	_sp_credito = Label.new()
	_sp_credito.text = "Creado por Darrin Rojas"
	_sp_credito.add_theme_font_size_override("font_size", 20)
	_sp_credito.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9, 0.9))
	_sp_credito.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_sp_credito.add_theme_constant_override("shadow_offset_x", 1)
	_sp_credito.add_theme_constant_override("shadow_offset_y", 1)
	_sp_credito.position = Vector2(24, 720 - 42)
	_splash_capa.add_child(_sp_credito)
	var escena := Node2D.new()
	escena.name = "Escena"
	_splash_capa.add_child(escena)
	# letras de ÑIOMO en sus huecos (alineadas por la base)
	_sp_letras.clear()
	_sp_slots.clear()
	var anchos: Array = []
	var total := 0.0
	for i in range(5):
		var tex := load("res://textures/letras/n%d.png" % i) as Texture2D
		anchos.append(tex.get_size())
		total += tex.get_size().x * 0.88 * SP_E
	var cx := 640.0 - total / 2.0
	for i in range(5):
		var sp := Sprite2D.new()
		sp.texture = load("res://textures/letras/n%d.png" % i) as Texture2D
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var w: float = (anchos[i] as Vector2).x * SP_E
		var h: float = (anchos[i] as Vector2).y * SP_E
		var slot := Vector2(cx + w / 2.0, 440.0 - h / 2.0)
		_sp_slots.append(slot)
		sp.position = slot + Vector2(0, -300)
		sp.scale = Vector2.ONE * SP_E * 0.6
		sp.modulate.a = 0.0
		escena.add_child(sp)
		_sp_letras.append(sp)
		cx += w * 0.88 + 6.0
	# orejas a los lados de la palabra
	for datos in [["oreja_i", Vector2(640.0 - total / 2.0 - 30.0, 398.0)], ["oreja_d", Vector2(640.0 + total / 2.0 + 30.0, 398.0)]]:
		var sp := Sprite2D.new()
		sp.texture = load("res://textures/letras/%s.png" % datos[0]) as Texture2D
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.position = datos[1]
		sp.scale = Vector2.ONE * SP_E
		sp.modulate.a = 0.0
		escena.add_child(sp)
		_sp_orejas.append(sp)
	# línea «My Friend»
	_sp_linea = Sprite2D.new()
	_sp_linea.texture = load("res://textures/letras/myfriend.png") as Texture2D
	_sp_linea.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sp_linea.position = Vector2(640, 108)
	_sp_linea.scale = Vector2.ONE * SP_E
	_sp_linea.modulate.a = 0.0
	escena.add_child(_sp_linea)
	# gorro sobre la Ñ
	_sp_gorro = Sprite2D.new()
	_sp_gorro.texture = load("res://textures/letras/gorro.png") as Texture2D
	_sp_gorro.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var slot0: Vector2 = _sp_slots[0]
	_sp_gorro_y = slot0.y - 118.0
	_sp_gorro.position = Vector2(slot0.x - 26.0, _sp_gorro_y - 190.0)
	_sp_gorro.scale = Vector2.ONE * SP_E
	_sp_gorro.modulate.a = 0.0
	escena.add_child(_sp_gorro)
	# Ñiomo (sprite del juego, píxel nítido)
	_sp_frames = [load("res://textures/char_down_0.png"), load("res://textures/char_down_1.png"), load("res://textures/char_down_2.png")]
	_sp_niomo = Sprite2D.new()
	_sp_niomo.texture = _sp_frames[0]
	_sp_niomo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sp_niomo.position = Vector2(640, 815)
	_sp_niomo.scale = Vector2.ONE * 1.7
	escena.add_child(_sp_niomo)
	# anillos del toque en el cristal (reserva de 3)
	_sp_anillos.clear()
	for i in range(3):
		var an := Sprite2D.new()
		an.texture = load("res://textures/letras/anillo.png") as Texture2D
		an.position = Vector2(745, 400)
		an.scale = Vector2.ONE * 0.25
		an.modulate.a = 0.0
		escena.add_child(an)
		_sp_anillos.append({"nodo": an, "nace": -10.0})
	# logo pintado completo para el asentado perfecto
	_sp_logo = Sprite2D.new()
	_sp_logo.texture = load("res://logo.png") as Texture2D
	_sp_logo.position = Vector2(640, 350)
	_sp_logo.scale = Vector2.ONE * 0.85
	_sp_logo.modulate.a = 0.0
	escena.add_child(_sp_logo)
	# sonido del cristal
	_sp_toc = AudioStreamPlayer.new()
	_sp_toc.stream = load("res://audio/vidrio.wav")
	_sp_toc.volume_db = -3.0
	_splash_capa.add_child(_sp_toc)
	_splash_activa = true

func _ease_out_cubic(p: float) -> float:
	return 1.0 - pow(1.0 - p, 3.0)

func _bounce_out(p: float) -> float:
	if p < 0.3636:
		return 7.5625 * p * p
	elif p < 0.7272:
		p -= 0.5454
		return 7.5625 * p * p + 0.75
	elif p < 0.9090:
		p -= 0.8181
		return 7.5625 * p * p + 0.9375
	p -= 0.9545
	return 7.5625 * p * p + 0.984375

func _splash_frame(paso: int) -> void:
	var orden := [1, 0, 2, 0]
	_sp_niomo.texture = _sp_frames[orden[paso % 4]]

func _splash_saltar() -> void:
	# salto directo al logo asentado
	_splash_t = 5.3
	_sp_logo.modulate.a = 1.0
	_sp_niomo.visible = false
	for sp in _sp_letras:
		(sp as Sprite2D).visible = false
	_sp_linea.visible = false
	_sp_gorro.visible = false
	for sp in _sp_orejas:
		(sp as Sprite2D).visible = false

func _actualizar_intro(delta: float) -> void:
	if not _splash_activa:
		return
	_splash_t += delta
	var t := _splash_t
	# --- Ñiomo: entra corriendo y se acerca mucho (0 → 1,15) ---
	if t < 1.15:
		var p := _ease_out_cubic(clampf(t / 1.15, 0.0, 1.0))
		_sp_niomo.position = Vector2(640, lerpf(815.0, 432.0, p) + sin(t * 18.0) * 4.0 * (1.0 - p))
		var esc := lerpf(1.7, 7.6, pow(p, 0.8))
		_sp_niomo.scale = Vector2.ONE * esc
		_splash_frame(int(t * 9.0))
	elif t < 2.55:
		# se inclina hacia el espectador y toca el cristal
		var pulso := 7.95
		if _sp_tap_i > 0 and t - _sp_taps[_sp_tap_i - 1] < 0.09:
			pulso = 8.1
		_sp_niomo.position = Vector2(648, 442)
		_sp_niomo.rotation = -0.09
		_sp_niomo.scale = Vector2.ONE * pulso
		_sp_niomo.texture = _sp_frames[0]
		if _sp_tap_i < _sp_taps.size() and t >= _sp_taps[_sp_tap_i]:
			_sp_toc.play()
			(_sp_anillos[_sp_tap_i] as Dictionary)["nace"] = t
			_sp_tap_i += 1
	elif t < 3.45:
		# vuelve corriendo a su sitio del logo
		var p2 := clampf((t - 2.55) / 0.9, 0.0, 1.0)
		var e2 := p2 * p2 * (3.0 - 2.0 * p2)
		_sp_niomo.position = Vector2(lerpf(648.0, 1030.0, e2), lerpf(442.0, 520.0, e2))
		_sp_niomo.rotation = lerpf(-0.09, 0.0, e2)
		_sp_niomo.scale = Vector2.ONE * lerpf(7.95, 2.6, e2)
		_splash_frame(int(t * 9.0))
	else:
		_sp_niomo.position = Vector2(1030, 520)
		_sp_niomo.scale = Vector2.ONE * 2.6
		_sp_niomo.rotation = 0.0
		_sp_niomo.texture = _sp_frames[0]
	# --- anillos del cristal ---
	for an in _sp_anillos:
		var d: Dictionary = an
		var edad: float = t - float(d["nace"])
		var nodo := d["nodo"] as Sprite2D
		if edad >= 0.0 and edad < 0.55:
			var pp := edad / 0.55
			nodo.scale = Vector2.ONE * lerpf(0.25, 1.5, pp)
			nodo.modulate.a = 0.95 * (1.0 - pp)
		else:
			nodo.modulate.a = 0.0
	# --- línea «My Friend» (3,45 → 3,85) ---
	if t > 3.45:
		var pl := clampf((t - 3.45) / 0.4, 0.0, 1.0)
		_sp_linea.modulate.a = pl
		_sp_linea.position.y = lerpf(96.0, 118.0, _ease_out_cubic(pl))
	# --- letras que caen rebotando (3,6 + 0,1 por letra) ---
	for i in range(_sp_letras.size()):
		var sp := _sp_letras[i] as Sprite2D
		var ini := 3.6 + i * 0.1
		if t > ini:
			if i == 0 and t - delta < ini:
				_sfx_victoria.play()
			var p3 := clampf((t - ini) / 0.62, 0.0, 1.0)
			var slot: Vector2 = _sp_slots[i]
			sp.position = Vector2(slot.x, slot.y - (1.0 - _bounce_out(p3)) * 300.0)
			sp.rotation = (1.0 - p3) * [-0.14, 0.1, -0.08, 0.12, -0.1][i]
			sp.scale = Vector2.ONE * SP_E * (0.6 + 0.4 * p3)
			sp.modulate.a = 1.0
	# --- orejas y gorro (4,5 / 4,55) ---
	if t > 4.5:
		for sp in _sp_orejas:
			(sp as Sprite2D).modulate.a = clampf((t - 4.5) / 0.25, 0.0, 1.0)
	if t > 4.55:
		var pg := clampf((t - 4.55) / 0.5, 0.0, 1.0)
		_sp_gorro.position.y = _sp_gorro_y - (1.0 - _bounce_out(pg)) * 190.0
		_sp_gorro.modulate.a = 1.0
	# --- asentado: el logo pintado cubre las piezas (4,9 → 5,3) ---
	if t > 4.9:
		_sp_logo.modulate.a = clampf((t - 4.9) / 0.4, 0.0, 1.0)
		if _sp_logo.modulate.a >= 1.0:
			_sp_niomo.visible = false
			for sp in _sp_letras:
				(sp as Sprite2D).visible = false
			_sp_linea.visible = false
			_sp_gorro.visible = false
			for sp in _sp_orejas:
				(sp as Sprite2D).visible = false
	# --- salida hacia el menú (6,1 → 6,7) ---
	if t > 6.1:
		var ps := clampf((t - 6.1) / 0.6, 0.0, 1.0)
		(_splash_capa.get_node("Fondo") as ColorRect).color.a = 1.0 - ps
		_sp_logo.modulate.a = 1.0 - ps
		if _sp_credito:
			_sp_credito.modulate.a = 0.9 * (1.0 - ps)
		if ps >= 1.0:
			_splash_activa = false
			_hud.mostrar_menu("My Friend Ñiomo")
			_splash_capa.queue_free()

func _input(evento: InputEvent) -> void:
	if _en_cine and _cine_modo == "creditos":
		if (evento is InputEventScreenTouch and (evento as InputEventScreenTouch).pressed) \
				or (evento is InputEventMouseButton and (evento as InputEventMouseButton).pressed):
			_saltar_creditos()
		return
	if _splash_activa and _splash_t < 5.3:
		if (evento is InputEventScreenTouch and (evento as InputEventScreenTouch).pressed) \
				or (evento is InputEventMouseButton and (evento as InputEventMouseButton).pressed):
			_splash_saltar()

# ------------------------------------------------------------------ audio
func _cargar_loop(ruta: String) -> AudioStream:
	var st := load(ruta) as AudioStream
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	elif st is AudioStreamWAV:
		var w := st as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	return st

func _crear_audio() -> void:
	_amb = AudioStreamPlayer.new()
	_amb.volume_db = -40.0
	add_child(_amb)
	_tension = AudioStreamPlayer.new()
	_tension.stream = _cargar_loop("res://audio/tension.wav")
	_tension.volume_db = -60.0
	_tension.call_deferred("play")  # en _ready el nodo aún entra al árbol
	add_child(_tension)
	_sfx_llama = AudioStreamPlayer.new()
	_sfx_llama.stream = load("res://audio/llama.wav")
	_sfx_llama.volume_db = -4.0
	add_child(_sfx_llama)
	_sfx_victoria = AudioStreamPlayer.new()
	_sfx_victoria.stream = load("res://audio/victoria.wav")
	_sfx_victoria.volume_db = -5.0
	add_child(_sfx_victoria)
	_sfx_rama = AudioStreamPlayer.new()
	_sfx_rama.volume_db = -19.0
	add_child(_sfx_rama)
	# v1.2.1: TODOS los flujos de ambiente y las ramas quedan cargados
	# desde el arranque. La v1.2 llamaba a load() dentro del bucle de
	# juego (al cambiar de mundo y, peor, en plena persecución con las
	# ramas del trol): el primer load() de cada archivo — leer y
	# parsear desde el APK — caía en el peor momento posible (la
	# entrada al mundo 4 y su primera caza). Ahora es memoria, no disco.
	for cfg in AMBIENTES.values():
		var clave := String(cfg[0])
		if not _cache_streams.has(clave):
			_cache_streams[clave] = _cargar_loop("res://audio/%s.ogg" % clave)
	for rama in ["rama1", "rama2"]:
		_cache_streams[rama] = load("res://audio/%s.ogg" % rama)

func _cambiar_ambiente(id: int) -> void:
	var cfg: Array = AMBIENTES[id]
	if String(cfg[0]) == _amb_clave and _amb.playing:
		_amb_vol = float(cfg[1])
		_amb.pitch_scale = float(cfg[2])
		return
	_amb_clave = String(cfg[0])
	_amb.stream = _cache_streams.get(_amb_clave,
		_cargar_loop("res://audio/%s.ogg" % _amb_clave))
	_amb.pitch_scale = float(cfg[2])
	_amb.volume_db = -40.0
	_amb.play()
	_amb_vol = float(cfg[1])

func _player3d_trol(ruta: String, pitch: float, pos: Vector3) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = load(ruta) as AudioStream
	p.pitch_scale = pitch
	p.unit_size = 7.0
	p.max_distance = 46.0
	p.position = pos
	_troll.add_child(p)
	return p

## Adaptación continua: el ambiente respira hacia su volumen; la capa de
## tensión sube con la persecución del trol y se apaga cuando duerme;
## sus pasos y su rugido son posicionales (se oyen según distancia/lado).
func _audio_adaptativo(delta: float) -> void:
	var duck := 0.0
	var tension_obj := -60.0
	if _troll and mundo_actual == 4 and estado == "JUEGO":
		match _troll.estado:
			"persecucion":
				tension_obj = -9.0
			"busqueda":
				tension_obj = -17.0
			"a_dormir":
				tension_obj = -20.0
			"dormido":
				duck = -5.0
			_:
				tension_obj = -27.0
		if _troll.estado != _trol_estado_prev:
			if _troll.estado == "persecucion" and _voz_trol:
				_voz_trol.play()
			_trol_estado_prev = _troll.estado
		if _troll.activo and _troll.estado in ["patrulla", "persecucion", "a_dormir"] and _pies_trol:
			_trol_paso_t -= delta
			if _trol_paso_t <= 0.0:
				_trol_paso_t = 0.38 if _troll.estado == "persecucion" else 0.62
				_pies_trol.pitch_scale = randf_range(0.92, 1.08)
				_pies_trol.play()
				if _troll.estado == "persecucion" and randf() < 0.4 and _rama_trol:
					_rama_trol.stream = _cache_streams["rama1" if randf() < 0.5 else "rama2"]
					_rama_trol.play()
	_amb.volume_db = move_toward(_amb.volume_db, _amb_vol + duck, delta * 9.0)
	_tension.volume_db = move_toward(_tension.volume_db, tension_obj, delta * 11.0)
	# ramas lejanas que crujen en los bosques (detalle de ambiente)
	if mundo_actual in [2, 8] and estado == "JUEGO":
		_rama_t -= delta
		if _rama_t <= 0.0:
			_rama_t = randf_range(7.0, 16.0)
			_sfx_rama.stream = _cache_streams["rama1" if randf() < 0.5 else "rama2"]
			_sfx_rama.pitch_scale = randf_range(0.9, 1.1)
			_sfx_rama.play()

## Botón ACCIÓN: enciende la llama del mundo si Ñiomo está cerca (2,8 m);
## si no, recuerda el objetivo. También vale la tecla E.
func _interactuar() -> void:
	if estado != "JUEGO":
		return
	var f: Dictionary = _faroles[mundo_actual]
	if not f["encendido"]:
		var pos_f: Vector3 = origen(mundo_actual) + (f["pos"] as Vector3)
		if _jugador.global_position.distance_to(pos_f) <= 2.8:
			_encender_farol(mundo_actual)
			return
	_hud.aviso("Acércate a la llama de este mundo y pulsa ACCIÓN")
