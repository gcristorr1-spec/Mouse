extends Control

## Joystick virtual: escribe el vector de movimiento que el caballero suma a
## las acciones Input del teclado (camino de entrada único).

var vector := Vector2.ZERO
var _toque := -1
var _centro := Vector2.ZERO
var _perilla := Vector2.ZERO
const RADIO := 78.0

func _ready() -> void:
	custom_minimum_size = Vector2(190, 190)
	_centro = size / 2.0
	_perilla = _centro
	mouse_filter = MOUSE_FILTER_STOP

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _toque == -1:
			_toque = event.index
			_actualizar(event.position)
		elif not event.pressed and event.index == _toque:
			_toque = -1
			vector = Vector2.ZERO
			_perilla = _centro
			queue_redraw()
	elif event is InputEventScreenDrag and event.index == _toque:
		_actualizar(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _toque == -1:
			_toque = -2
			_actualizar(event.position)
		elif not event.pressed and _toque == -2:
			_toque = -1
			vector = Vector2.ZERO
			_perilla = _centro
			queue_redraw()
	elif event is InputEventMouseMotion and _toque == -2:
		_actualizar(event.position)

func _actualizar(pos: Vector2) -> void:
	var d: Vector2 = pos - _centro
	if d.length() > RADIO:
		d = d.normalized() * RADIO
	_perilla = _centro + d
	vector = d / RADIO
	queue_redraw()

func _draw() -> void:
	draw_circle(_centro, RADIO + 10.0, Color(1, 1, 1, 0.13))
	draw_arc(_centro, RADIO + 10.0, 0, TAU, 40, Color(1, 1, 1, 0.45), 2.5)
	draw_circle(_perilla, 30.0, Color(1, 1, 1, 0.35))
