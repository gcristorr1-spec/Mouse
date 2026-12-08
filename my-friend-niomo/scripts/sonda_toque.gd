extends Node3D
## SONDA DE TOQUE (diagnóstico v1.1) — ¿la palanca sigue recibiendo el
## arrastre cuando el dedo SALE de su rectángulo (240×240), como pasa con el
## pulgar en el teléfono? Y ¿recibe la SOLTADA si ocurre fuera? Ruta táctil
## real (Input.parse_input_event), igual que la suite oficial.

var _juego: Node
var _palanca: Control
var _fase := "inicio"
var _t := 0

func _ready() -> void:
	_juego = load("res://escenas/juego.tscn").instantiate()
	add_child(_juego)
	for h in _juego.get_children():
		if h is CanvasLayer and (h as CanvasLayer).layer == 2:
			h.visible = false
	_juego._we.environment.glow_enabled = false
	_juego._sol.shadow_enabled = false
	for id in _juego._climas.keys():
		(_juego._climas[id] as Node3D).visible = false
	_juego._luciernagas_hub.visible = false

func _fisica(p: Vector2) -> Vector2:
	var f := Vector2(get_window().size) / Vector2(1280.0, 720.0)
	return p * f

func _ev_touch(idx: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = _fisica(pos)
	e.pressed = pressed
	Input.parse_input_event(e)

func _ev_drag(idx: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = _fisica(pos)
	e.relative = Vector2.ZERO
	Input.parse_input_event(e)

func _buscar_boton(n: Node, texto: String) -> Button:
	if n is Button and (n as Button).text.to_upper().contains(texto):
		return n as Button
	for h in n.get_children():
		var r := _buscar_boton(h, texto)
		if r != null:
			return r
	return null

func _centro() -> Vector2:
	return _palanca.get_global_rect().get_center()

func _physics_process(_delta: float) -> void:
	_t += 1
	match _fase:
		"inicio":
			if _t >= 30:
				var b := _buscar_boton(_juego._hud, "JUGAR")
				for pr in [true, false]:
					_ev_touch(0, b.get_global_rect().get_center(), pr)
				_fase = "espera"
				_t = 0
		"espera":
			if _juego.estado == "JUEGO":
				_palanca = _juego._hud.palanca
				_ev_touch(1, _centro(), true)
				_fase = "dentro"
				_t = 0
		"dentro":
			# arrastre corto DENTRO del rectángulo (40 px arriba)
			_ev_drag(1, _centro() + Vector2(0, -40))
			if _t >= 25:
				print("TOQUE dentro  valor=", _palanca.valor, " objetivo=", _palanca._objetivo)
				_fase = "fuera"
				_t = 0
		"fuera":
			# arrastre MUY fuera del rectángulo (260 px arriba: sale del todo)
			_ev_drag(1, _centro() + Vector2(0, -260))
			if _t >= 25:
				print("TOQUE fuera   valor=", _palanca.valor, " objetivo=", _palanca._objetivo)
				_fase = "soltar_fuera"
				_t = 0
		"soltar_fuera":
			_ev_touch(1, _centro() + Vector2(0, -260), false)
			if _t >= 25:
				print("TOQUE soltar  valor=", _palanca.valor, " toque_id=", _palanca._toque_id)
				# ¿responde a un toque NUEVO tras soltar fuera?
				_ev_touch(1, _centro(), true)
				_fase = "reintento"
				_t = 0
		"reintento":
			_ev_drag(1, _centro() + Vector2(60, 0))
			if _t >= 25:
				print("TOQUE reintento valor=", _palanca.valor, " toque_id=", _palanca._toque_id)
				print("TOQUE FIN")
				get_tree().quit()
