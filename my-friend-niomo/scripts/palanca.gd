extends Control
## Palanca virtual (joystick táctil) — patrón de la casa (Balde Water Go):
## misma ruta de entrada real que usan los botones: InputEventScreenTouch /
## Drag llegan por _gui_input con posiciones LOCALES. Ratón para pruebas.

var valor := Vector2.ZERO
var _objetivo := Vector2.ZERO

func _process(delta: float) -> void:
	# respuesta suave pero inmediata: la palanca persigue al dedo sin tirones
	var k := 1.0 - exp(-22.0 * delta)
	valor = valor.lerp(_objetivo, k)
	if valor.length() < 0.01 and _objetivo == Vector2.ZERO:
		valor = Vector2.ZERO
	queue_redraw()
var _toque_id := -1
var _centro := Vector2.ZERO
var _radio := 100.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(240, 240)

func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, _radio, Color(1, 1, 1, 0.16))
	draw_arc(c, _radio, 0, TAU, 48, Color(1, 1, 1, 0.55), 4.0)
	var p := c + _objetivo * (_radio - 34.0)
	draw_circle(p, 40.0, Color(1, 1, 1, 0.45))
	draw_circle(p, 40.0, Color(0.1, 0.55, 0.8, 0.85))

func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch:
		var t := evento as InputEventScreenTouch
		if t.pressed and _toque_id == -1:
			_toque_id = t.index
			_centro = size * 0.5
			_actualizar(t.position)
		elif not t.pressed and t.index == _toque_id:
			_toque_id = -1
			_objetivo = Vector2.ZERO
			valor = Vector2.ZERO
			queue_redraw()
	elif evento is InputEventScreenDrag:
		var dr := evento as InputEventScreenDrag
		if dr.index == _toque_id:
			_actualizar(dr.position)
	elif evento is InputEventMouseButton:
		var mb := evento as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and _toque_id == -1:
				_toque_id = 999
				_centro = size * 0.5
				_actualizar(mb.position)
			elif not mb.pressed and _toque_id == 999:
				_toque_id = -1
				_objetivo = Vector2.ZERO
				valor = Vector2.ZERO
				queue_redraw()
	elif evento is InputEventMouseMotion and _toque_id == 999:
		_actualizar((evento as InputEventMouseMotion).position)

func _actualizar(pos: Vector2) -> void:
	var v := (pos - _centro) / (_radio - 20.0)
	if v.length() > 1.0:
		v = v.normalized()
	# zona muerta del 16 % con reescalado: sin deriva al centro, arranque suave
	var m := v.length()
	if m < 0.16:
		_objetivo = Vector2.ZERO
	else:
		_objetivo = v.normalized() * ((m - 0.16) / 0.84)
	queue_redraw()
