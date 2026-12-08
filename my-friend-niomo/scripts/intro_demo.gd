extends Node3D
## DEMO COMPLETA para Darrin: primero la INTRO ANIMADA del logo (el
## juego arranca normal, con su splash: Ñiomo corre, toca el cristal,
## las letras rebotan), luego toque real en JUGAR y la gira a código por
## los 10 mundos (misma máquina de segmentos que demo.gd). HUD oculto
## durante la gira para que se vea cine. --corte=N corta a los N frames.

var _juego: Node
var _f := 0
var _etapa := 0
var _corte := 0
var _seg := -1
var _seg_f := 0
var _fase := 0
var _ruta: Array = []
var _paso := 0
var _progreso := 0.0

const TOPES := [300, 200, 160, 780, 150, 150, 150, 150, 150, 160, 300]

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--corte="):
			_corte = int(a.trim_prefix("--corte="))
	_juego = load("res://escenas/juego.tscn").instantiate()
	add_child(_juego)

func _buscar_boton(n: Node, texto: String) -> Button:
	if n is Button and (n as Button).text == texto:
		return n as Button
	for h in n.get_children():
		var r := _buscar_boton(h, texto)
		if r != null:
			return r
	return null

func _tap_centro(b: Button) -> void:
	var c := b.get_global_rect().get_center()
	var vp := get_viewport().get_visible_rect().size
	c = Vector2(c.x * vp.x / 1280.0, c.y * vp.y / 720.0)
	for presionado in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = c
		e.pressed = presionado
		Input.parse_input_event(e)

func _ir_a(ruta: Array) -> void:
	_ruta = ruta
	_paso = 0

func _caminar() -> bool:
	var jug = _juego._jugador
	if _paso >= _ruta.size():
		jug.entrada = Vector2.ZERO
		return true
	var t: Array = _ruta[_paso]
	var destino: Vector3 = _juego.origen(int(t[0])) + Vector3(float(t[1]), 0, float(t[2]))
	var d := Vector2(destino.x - jug.global_position.x, destino.z - jug.global_position.z)
	if d.length() < 0.55:
		_paso += 1
		if _paso >= _ruta.size():
			jug.entrada = Vector2.ZERO
			return true
	else:
		jug.entrada = d.normalized()
	return false

func _segmento(n: int) -> void:
	_seg = n
	_seg_f = 0
	_fase = 0
	var jug = _juego._jugador
	jug.corriendo = false
	match n:
		0:
			_progreso = 0.0
			_ir_a([[1, 0.0, 10.6]])
		1:
			_ir_a([[1, -3.0, 6.5], [1, -3.0, 4.4], [1, -3.0, 2.2], [1, -3.0, -0.8],
				[1, -1.5, -3.8], [1, 0.0, -6.0], [1, 0.0, -10.8], [1, -16.0, -11.6], [1, -16.0, -12.4],
				[2, -2.0, 6.0], [2, -5.0, -2.8]])
		2:
			_juego.fijar_mundo(3, Vector3(4.0, 0, 0.0))
			_ir_a([[3, 10.0, 4.6]])
		3:
			_juego.fijar_mundo(4, Vector3(-3.0, 0, 11.4))
			_ir_a([[4, 2.0, -2.0]])
		4:
			_juego.fijar_mundo(5, Vector3(-11.0, 0, -3.0))
			_ir_a([[5, -11.0, -6.6]])
		5:
			_juego.fijar_mundo(6, Vector3(0.0, 0, -6.0))
			_ir_a([[6, 0.0, -9.6]])
		6:
			_juego.fijar_mundo(7, Vector3(0.0, 0, 7.6))
			_ir_a([[7, 0.0, 4.6]])
		7:
			_juego.fijar_mundo(8, Vector3(8.0, 0, -1.0))
			_ir_a([[8, 8.0, -4.6]])
		8:
			_juego.fijar_mundo(9, Vector3(0.0, 0, -1.0))
			_ir_a([[9, 0.0, -4.6]])
		9:
			_juego.fijar_mundo(10, Vector3(9.0, 0, 6.0))
			_ir_a([[10, 12.6, 6.0]])
		10:
			_juego.fijar_mundo(1, Vector3(0.0, 0, -6.0))
			_ir_a([[1, 0.0, -9.0]])

func _physics_process(_delta: float) -> void:
	_f += 1
	if _corte > 0 and _f >= _corte:
		print("INTRO_DEMO_CORTE en frame ", _f, " etapa ", _etapa, " seg ", _seg)
		get_tree().quit()
		return
	match _etapa:
		0:  # arrancar la intro animada
			if _f == 5:
				_juego._splash()
				_etapa = 1
		1:  # esperar a que la intro termine y salga el menú
			if _f > 30 and not _juego._splash_activa:
				# la demo no depende del toque en el menú: arranca el juego
				# con su propio método de inicio (el del botón JUGAR)
				_juego._on_jugar()
				_etapa = 2
		2:  # ya en juego: ocultar HUD y empezar la gira
			if _f > 30 and _juego.estado == "JUEGO":
				_juego._hud.visible = false
				_segmento(0)
				_etapa = 3
		3:
			_gira()

func _gira() -> void:
	_seg_f += 1
	if _juego.mundo_actual == 1:
		var obj := _progreso
		if _seg == 0:
			obj = clampf(float(_seg_f) / 460.0, 0.0, 1.0) * 0.3
		elif _seg == 10:
			obj = 0.3 + clampf(float(_seg_f) / 380.0, 0.0, 1.0) * 0.7
		if absf(obj - _progreso) > 0.001:
			_progreso = obj
			_juego.progreso_extra = _progreso
			_juego._ambiente.aplicar(_juego._we, _juego._sol, _juego._defs[1], _progreso)
			_juego._ambiente.set_clima_intensidad(_juego._climas[1], 1.0 - 0.7 * _progreso)
	var fin := false
	match _seg:
		0:
			if _seg_f == 100 and _juego._tren:
				_juego._tren._reloj = 0.1
			if _seg_f < 240:
				_caminar()
			elif _fase == 0:
				_fase = 1
				_ir_a([[1, -3.0, 6.5], [1, -3.0, 4.4], [1, -3.0, 2.2], [1, -3.0, -0.8],
					[1, 1.5, -4.0], [1, 3.4, -0.85], [1, 3.4, -2.2]])
			else:
				fin = _caminar() and _juego.llamas >= 1
		1:
			fin = _caminar() and _juego.llamas >= 2
		2:
			fin = _caminar() and _juego.llamas >= 3
		3:
			fin = _seg_trol()
		4, 5, 6, 7, 8, 9:
			fin = _caminar() and _juego.llamas >= _seg + 1
		10:
			_caminar()
			if _seg_f == 120:
				for id in range(1, 11):
					_juego.encender_farol_debug(id)
			fin = _seg_f >= 379
	if _seg_f > int(TOPES[_seg]):
		fin = true
	if fin:
		if _seg >= 10:
			print("INTRO_DEMO_FIN frames totales ", _f)
			get_tree().quit()
		elif _seg == 3:
			_segmento(9)  # corte corto: del trol al acantilado
		elif _seg == 9:
			_segmento(10)
		else:
			_segmento(_seg + 1)

func _seg_trol() -> bool:
	var jug = _juego._jugador
	var trol = _juego._troll
	match _fase:
		0:
			if trol and trol.estado == "persecucion":
				_fase = 1
				jug.corriendo = true
				_ir_a([[4, 9.0, -6.0], [4, 12.0, -11.3]])
			else:
				_caminar()
		1:
			_caminar()
			if jug.escondido:
				_fase = 2
				jug.corriendo = false
				jug.entrada = Vector2.ZERO
			elif _seg_f > 500 and trol and trol.estado == "patrulla":
				_fase = 0
				_ir_a([[4, 2.0, -2.0]])
		2:
			jug.entrada = Vector2.ZERO
			if trol and trol.estado == "dormido":
				_fase = 3
				_ir_a([[4, 9.0, -5.0], [4, 7.0, -2.0]])
		3:
			return _caminar() and _juego.llamas >= 4
	return false
