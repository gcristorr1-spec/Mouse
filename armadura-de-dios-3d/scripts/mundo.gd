extends Node3D

## Mundo de la PRUEBA: claro de bosque en 3D pixel art, cámara diagonal fija
## (yaw 45°, pitch 40°) que sigue al caballero. Sin menú/guardado/pausa:
## la prueba es de estilo y mecánicas.

const CAM_YAW := 45.0
const CAM_PITCH := 40.0
const CAM_DIST := 13.5

var caballero: CharacterBody3D
var dragon: Node3D
var _camara: Camera3D
var _rig: Node3D
var _joystick: Control
var _corazones: Array[TextureRect] = []
var _icono_espada: TextureRect
var _icono_escudo: TextureRect
var _etq_dragon: Label
var _panel_fin: PanelContainer
var superada := false

func _ready() -> void:
	add_to_group("mundo")
	_construir_ambiente()
	_construir_nivel()
	_construir_personajes()
	_construir_camara()
	_construir_hud()
	_construir_tactil()

func _construir_ambiente() -> void:
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-52, -35, 0)
	sol.light_energy = 1.15
	sol.shadow_enabled = true
	add_child(sol)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.5, 0.7, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.82, 0.95)
	env.ambient_light_energy = 0.55
	we.environment = env
	add_child(we)

func _construir_nivel() -> void:
	var hierba := Util.material("hierba", Vector3(13, 10, 1))
	var tierra := Util.material("tierra", Vector3(10, 1.4, 1))
	var madera := Util.material("madera", Vector3(1.5, 1.5, 1))
	var piedra := Util.material("piedra", Vector3(1.6, 1.6, 1))
	var hoja := Util.material("hoja", Vector3(1.6, 1.6, 1))
	# suelo principal con profundidad X/Z
	add_child(Util.cuerpo_estatico(Vector3(46, 1, 36), hierba, Vector3(0, -0.5, 0)))
	# camino de tierra hacia la arena
	add_child(Util.cuerpo_estatico(Vector3(38, 0.14, 4.4), tierra, Vector3(0, 0.03, 0)))
	# plataformas a distinta altura
	add_child(Util.cuerpo_estatico(Vector3(3.4, 1.2, 3.4), piedra, Vector3(-5, 0.6, -7)))
	add_child(Util.cuerpo_estatico(Vector3(3.0, 2.4, 3.0), piedra, Vector3(1.5, 1.2, -8)))
	add_child(Util.cuerpo_estatico(Vector3(3.4, 0.7, 3.4), madera, Vector3(-2, 0.35, 7.5)))
	add_child(Util.cuerpo_estatico(Vector3(2.2, 0.45, 2.2), madera, Vector3(-3.6, 0.22, 4.6)))
	# árboles en bloques
	var arboles := [Vector3(-14, 0, -8), Vector3(-10, 0, 6), Vector3(-3, 0, -12), Vector3(4, 0, 10),
		Vector3(7, 0, -11), Vector3(-16, 0, 11), Vector3(10, 0, 12), Vector3(-8, 0, -13), Vector3(12, 0, -8)]
	for p in arboles:
		_arbol(p, hoja)
	# rocas
	var rocas := [Vector3(-12, 0, 2.5), Vector3(-1, 0, 12), Vector3(6, 0, -5.5), Vector3(9, 0, 5), Vector3(-15, 0, -3)]
	for p in rocas:
		var r := Util.cuerpo_estatico(Vector3(1.1, 0.8, 0.9), piedra, p + Vector3(0, 0.4, 0))
		r.rotation.y = p.x * 0.7
		add_child(r)
	# setos de la arena del dragón (x >= 11.5): marco de piedras con entrada
	for z in [-7.0, -5.2, 5.2, 7.0]:
		add_child(Util.cuerpo_estatico(Vector3(1.2, 1.4, 1.6), piedra, Vector3(11.5, 0.7, z)))
	for x in [13.5, 16.5, 19.5]:
		add_child(Util.cuerpo_estatico(Vector3(1.6, 1.4, 1.2), piedra, Vector3(x, 0.7, -8.2)))
		add_child(Util.cuerpo_estatico(Vector3(1.6, 1.4, 1.2), piedra, Vector3(x, 0.7, 8.2)))

func _arbol(p: Vector3, hoja: Material) -> void:
	var tronco := Util.material("madera")
	add_child(Util.cuerpo_estatico(Vector3(0.55, 2.3, 0.55), tronco, p + Vector3(0, 1.15, 0)))
	var copa := Node3D.new()
	copa.position = p + Vector3(0, 3.1, 0)
	copa.add_child(Util.caja(Vector3(2.5, 1.7, 2.5), hoja))
	copa.add_child(Util.caja(Vector3(1.7, 1.1, 1.7), hoja, Vector3(0.3, 1.0, 0.2)))
	add_child(copa)

func _construir_personajes() -> void:
	caballero = preload("res://scripts/caballero.gd").new()
	caballero.position = Vector3(-17, 0.1, 0)
	add_child(caballero)
	var datos := [
		[Vector3(-8, 0.1, -3.5), Vector3(-3, 0.1, -3.5)],
		[Vector3(-2, 0.1, 4.5), Vector3(3, 0.1, 4.5)],
		[Vector3(4.5, 0.1, -4), Vector3(8.5, 0.1, -4)],
		[Vector3(7, 0.1, 3.5), Vector3(10, 0.1, 3.5)],
	]
	for d in datos:
		var e = preload("res://scripts/esqueleto.gd").new()
		add_child(e)
		e.colocar(d[0], d[1])
	dragon = preload("res://scripts/dragon.gd").new()
	dragon.position = Vector3(17.5, 0, 0)
	add_child(dragon)

func _construir_camara() -> void:
	_rig = Node3D.new()
	add_child(_rig)
	_camara = Camera3D.new()
	_camara.fov = 50.0
	_rig.add_child(_camara)
	_posicionar_camara(1.0)
	caballero.fijar_camara(_camara)

func _posicionar_camara(suavidad: float) -> void:
	var yaw := deg_to_rad(CAM_YAW)
	var pitch := deg_to_rad(CAM_PITCH)
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var destino: Vector3 = caballero.global_position + Vector3(0, 0.8, 0)
	_rig.global_position = _rig.global_position.lerp(destino, suavidad) if suavidad < 1.0 else destino
	_camara.global_position = _rig.global_position + dir * CAM_DIST
	_camara.look_at(_rig.global_position, Vector3.UP)

func _process(delta: float) -> void:
	if caballero:
		_posicionar_camara(clampf(delta * 5.0, 0.0, 1.0))
		caballero.joy_vector = _joystick.vector if _joystick else Vector2.ZERO
		_refrescar_hud()

func _refrescar_hud() -> void:
	for i in _corazones.size():
		_corazones[i].visible = caballero.vida > i
	if _icono_espada:
		_icono_espada.modulate = Color(1, 1, 1, 1) if caballero.espada_en_mano else Color(0.35, 0.35, 0.35, 0.7)
	if _icono_escudo:
		_icono_escudo.modulate = Color(0.55, 0.8, 1, 1) if caballero.escudo_activo else Color(1, 1, 1, 0.9)

func _construir_hud() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	var fila := HBoxContainer.new()
	fila.set_anchors_preset(Control.PRESET_TOP_LEFT)
	fila.position = Vector2(14, 10)
	fila.add_theme_constant_override("separation", 4)
	capa.add_child(fila)
	var tex_cor: Texture2D = load("res://texturas/corazon.png")
	for i in 3:
		var tr := TextureRect.new()
		tr.texture = tex_cor
		tr.custom_minimum_size = Vector2(30, 30)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fila.add_child(tr)
		_corazones.append(tr)
	var sep := Control.new()
	sep.custom_minimum_size = Vector2(14, 1)
	fila.add_child(sep)
	_icono_espada = TextureRect.new()
	_icono_espada.texture = load("res://texturas/icono_espada.png")
	_icono_espada.custom_minimum_size = Vector2(30, 30)
	_icono_espada.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fila.add_child(_icono_espada)
	_icono_escudo = TextureRect.new()
	_icono_escudo.texture = load("res://texturas/icono_escudo.png")
	_icono_escudo.custom_minimum_size = Vector2(30, 30)
	_icono_escudo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fila.add_child(_icono_escudo)
	# vida del dragón (texto simple arriba a la derecha)
	var etq := Label.new()
	etq.name = "VidaDragon"
	_etq_dragon = etq
	etq.anchor_left = 1.0
	etq.anchor_right = 1.0
	etq.offset_left = -260
	etq.offset_right = -14
	etq.offset_top = 10
	etq.offset_bottom = 40
	etq.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	etq.add_theme_font_size_override("font_size", 19)
	etq.add_theme_color_override("font_color", Color(0.45, 0.08, 0.05))
	etq.add_theme_color_override("font_shadow_color", Color(1, 1, 1, 0.85))
	etq.add_theme_constant_override("shadow_offset_x", 1)
	etq.add_theme_constant_override("shadow_offset_y", 1)
	capa.add_child(etq)
	# ayuda de controles
	var ayuda := Label.new()
	ayuda.text = "WASD mover · Espacio saltar · J espada · K lanzar · L guardia · C escudo"
	ayuda.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ayuda.position = Vector2(14, -30)
	ayuda.add_theme_font_size_override("font_size", 14)
	ayuda.modulate = Color(1, 1, 1, 0.75)
	capa.add_child(ayuda)
	# panel de fin de la prueba
	_panel_fin = PanelContainer.new()
	_panel_fin.set_anchors_preset(Control.PRESET_CENTER)
	_panel_fin.position = Vector2(-210, -70)
	_panel_fin.size = Vector2(420, 140)
	var caja := VBoxContainer.new()
	_panel_fin.add_child(caja)
	var titulo := Label.new()
	titulo.text = "¡Prueba superada!"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 34)
	caja.add_child(titulo)
	var sub := Label.new()
	sub.text = "Has vencido al dragón con la Armadura de Dios.\n«...tomad el escudo de la fe... y la espada del Espíritu» (Ef 6:16-17)"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	caja.add_child(sub)
	_panel_fin.visible = false
	capa.add_child(_panel_fin)

func _construir_tactil() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	_joystick = preload("res://scripts/joystick.gd").new()
	_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.position = Vector2(18, -208)
	_joystick.size = Vector2(190, 190)
	capa.add_child(_joystick)
	var columna := VBoxContainer.new()
	columna.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	columna.position = Vector2(-312, -208)
	columna.size = Vector2(294, 190)
	columna.add_theme_constant_override("separation", 8)
	capa.add_child(columna)
	var fila1 := HBoxContainer.new()
	fila1.add_theme_constant_override("separation", 8)
	columna.add_child(fila1)
	var fila2 := HBoxContainer.new()
	fila2.add_theme_constant_override("separation", 8)
	columna.add_child(fila2)
	_boton(fila1, "⚔ ESPADA", "espada")
	_boton(fila1, "🌀 LANZAR", "lanzar")
	_boton(fila1, "SALTO", "saltar")
	_boton(fila2, "🛡 GUARDIA", "guardia")
	_boton(fila2, "✝ ESCUDO", "escudo")
	var nota := Label.new()
	nota.text = ""
	columna.add_child(nota)

func _boton(padre: Control, texto: String, accion: String) -> void:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(92, 56)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	b.button_down.connect(func() -> void: Input.action_press(accion))
	b.button_up.connect(func() -> void: Input.action_release(accion))
	padre.add_child(b)

func _physics_process(_delta: float) -> void:
	if _etq_dragon and dragon:
		_etq_dragon.text = "🐉 Dragón: %d/%d" % [maxi(dragon.vida, 0), dragon.vida_max] if dragon.vida > 0 else "🐉 ¡Dragón vencido!"

func prueba_superada() -> void:
	superada = true
	_panel_fin.visible = true
