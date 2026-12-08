extends Node3D
## SONDA LEG8 (diagnóstico): reproduce aislada la pierna hub→mundo 8 de
## la cadena (salida desde el punto de llegada de m07) con trazado de
## posición, entrada de palanca y contador de la red anti-atascos.

var _juego: Node
var _palanca: Control
var _btn_correr: Button
var _t := 0
var _toque_activo := false
var _ultimo_reapunte := -100
var _correr_activo := false
var _fase := "inicio"

var _dest_chequeo := Vector3(9999, 0, 9999)
var _pos_chequeo := Vector3.ZERO
var _frame_chequeo := 0
var _desvio := 0
var _lado_desvio := 1.0

func _ready() -> void:
	_juego = load("res://escenas/juego.tscn").instantiate()
	add_child(_juego)
	_juego._we.environment.glow_enabled = false
	_juego._sol.shadow_enabled = false
	for id in _juego._climas.keys():
		(_juego._climas[id] as Node3D).visible = false
	_juego._luciernagas_hub.visible = false

func _buscar_boton(n: Node, texto: String) -> Button:
	if n is Button and (n as Button).text.to_upper().contains(texto):
		return n as Button
	for h in n.get_children():
		var r := _buscar_boton(h, texto)
		if r != null:
			return r
	return null

func _fisica(p: Vector2) -> Vector2:
	var f := Vector2(get_window().size) / Vector2(1280.0, 720.0)
	return p * f

func _tap(pos: Vector2) -> void:
	for pr in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = _fisica(pos)
		e.pressed = pr
		Input.parse_input_event(e)

func _joy_press() -> void:
	var e := InputEventScreenTouch.new()
	e.index = 1
	e.position = _fisica(_palanca.get_global_rect().get_center())
	e.pressed = true
	Input.parse_input_event(e)
	_toque_activo = true

func _joy_drag(dir: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 1
	e.position = _fisica(_palanca.get_global_rect().get_center() + dir * 78.0)
	e.relative = dir * 10.0
	Input.parse_input_event(e)

func _joy_release() -> void:
	var e := InputEventScreenTouch.new()
	e.index = 1
	e.position = _fisica(_palanca.get_global_rect().get_center())
	e.pressed = false
	Input.parse_input_event(e)
	_toque_activo = false

func _correr(on: bool) -> void:
	if _btn_correr == null or on == _correr_activo:
		return
	_correr_activo = on
	var e := InputEventScreenTouch.new()
	e.index = 2
	e.position = _fisica(_btn_correr.get_global_rect().get_center())
	e.pressed = on
	Input.parse_input_event(e)

func _conducir(destino: Vector3, tol := 0.6) -> bool:
	var jug = _juego._jugador
	var d := Vector2(destino.x - jug.global_position.x, destino.z - jug.global_position.z)
	if d.length() <= tol:
		if _toque_activo:
			_joy_release()
		return true
	if not _toque_activo:
		_joy_press()
	var ahora := Engine.get_physics_frames()
	if destino != _dest_chequeo:
		_dest_chequeo = destino
		_pos_chequeo = jug.global_position
		_frame_chequeo = ahora
		_desvio = 0
	elif ahora - _frame_chequeo > 60:
		if jug.global_position.distance_to(_pos_chequeo) < 0.2:
			_desvio = 55
			_lado_desvio *= -1.0
			print("SONDA_LEG8 DESVIO activado lado=", _lado_desvio, " pos=", jug.global_position)
		_pos_chequeo = jug.global_position
		_frame_chequeo = ahora
	if ahora - _ultimo_reapunte >= 9:
		_ultimo_reapunte = ahora
		var dirn := d.normalized()
		if _desvio > 0:
			_desvio -= 9
			dirn = Vector2(-dirn.y, dirn.x) * _lado_desvio
		_joy_drag(dirn)
	return false

var _ruta: Array = []
var _paso_ruta := 0

func _seguir_ruta(tol := 0.65) -> bool:
	if _paso_ruta >= _ruta.size():
		return true
	var p: Array = _ruta[_paso_ruta]
	var destino: Vector3 = _juego.origen(int(p[0])) + Vector3(float(p[1]), 0, float(p[2]))
	if _conducir(destino, tol):
		_paso_ruta += 1
		return _paso_ruta >= _ruta.size()
	return false

func _physics_process(_delta: float) -> void:
	_t += 1
	var jug = _juego._jugador
	match _fase:
		"inicio":
			if _t >= 30:
				var b := _buscar_boton(_juego._hud, "JUGAR")
				_tap(b.get_global_rect().get_center())
				_fase = "espera"
		"espera":
			if _juego.estado == "JUEGO":
				_palanca = _juego._hud.palanca
				_btn_correr = _buscar_boton(_juego._hud, "CORRER")
				for i in range(1, 7):
					_juego.encender_farol_debug(i)
				_juego.fijar_mundo(1, Vector3(3.36, 0, -10.5))
				_ruta = [[1, 8.0, -11.6], [1, 8.0, -12.6]]
				_paso_ruta = 0
				_correr(true)
				_t = 0
				_fase = "drive"
				print("SONDA_LEG8 drive desde ", jug.global_position)
		"drive":
			if _juego.mundo_actual != 1:
				print("SONDA_LEG8 CRUZÓ a mundo ", _juego.mundo_actual, " en frame ", _t, " pos=", jug.global_position)
				get_tree().quit(1)
				return
			if _t % 15 == 0:
				print("SONDA_LEG8 f=", _t, " pos=", jug.global_position, " entrada=", jug.entrada, " desatascos=", jug.desatascos, " desvio=", _desvio)
			if _seguir_ruta(0.5):
				print("SONDA_LEG8 LLEGÓ sin cruzar (mundo=", _juego.mundo_actual, ") pos=", jug.global_position)
				get_tree().quit(0)
			elif _t > 600:
				print("SONDA_LEG8 TIMEOUT pos=", jug.global_position)
				get_tree().quit(2)
