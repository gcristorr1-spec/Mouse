extends Node

## Autotest de CONTROL TACTIL REAL: inyecta InputEventScreenTouch/Drag
## sobre el joystick y el boton Interactuar. SIN teletransportar durante
## la fase de movimiento. Imprime TOUCH_AUTOTEST_PASS / FAIL.

var main: Node
var fallos: Array = []

func _toque(pos: Vector2, presionado: bool, indice := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = indice
	e.position = pos
	e.pressed = presionado
	Input.parse_input_event(e)

func _arrastre(pos: Vector2, indice := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = indice
	e.position = pos
	Input.parse_input_event(e)

func _ready() -> void:
	var ps: PackedScene = load("res://main.tscn")
	main = ps.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	main._iniciar()
	await get_tree().process_frame
	if not main.controles.visible:
		fallos.append("controles_no_visibles")
	# ---------- fase 1: movimiento por joystick ----------
	var pos0: Vector3 = main.player.position
	var recto: Rect2 = main.joy_base.get_global_rect()
	var centro := recto.get_center()
	print("TOUCH_TEST joy_rect=", recto, " viewport=", get_viewport().get_visible_rect().size)
	if recto.size.x < get_viewport().get_visible_rect().size.x * 0.15:
		fallos.append("joystick_menor_15pct")
	_toque(centro, true)
	await get_tree().process_frame
	# arrastrar a la derecha (entrada x=+1)
	_arrastre(centro + Vector2(recto.size.x * 0.45, 0))
	await get_tree().create_timer(1.1).timeout
	_toque(centro + Vector2(recto.size.x * 0.45, 0), false)
	await get_tree().process_frame
	await get_tree().process_frame
	var desp: Vector3 = main.player.position - pos0
	desp.y = 0.0
	var esperado := Vector3(1, 0, 0).rotated(Vector3.UP, main.cam_yaw)
	print("TOUCH_TEST desplazamiento=", desp, " dist=", desp.length(), " joy_vec_final=", main.joy_vec)
	if desp.length() < 1.5:
		fallos.append("sin_movimiento dist=%.2f" % desp.length())
	elif desp.normalized().dot(esperado) < 0.7:
		fallos.append("direccion_incorrecta dot=%.2f" % desp.normalized().dot(esperado))
	if main.joy_vec != Vector2.ZERO:
		fallos.append("joy_no_se_solto")
	# ---------- fase 2: boton Interactuar por toque ----------
	main.player.position = main.bartimeo.global_position + Vector3(1.5, 0, 1.5)
	await get_tree().process_frame
	var bc: Vector2 = main.btn_interact.get_global_rect().get_center()
	print("TOUCH_TEST btn_interact_rect=", main.btn_interact.get_global_rect())
	_toque(bc, true, 1)
	await get_tree().process_frame
	_toque(bc, false, 1)
	await get_tree().process_frame
	await get_tree().process_frame
	print("TOUCH_TEST seq=", main.seq, " milagros=", main.milagros)
	if main.seq != "bartimeo" and not main.hecho["bartimeo"]:
		fallos.append("boton_interactuar_no_recibido")
	if fallos.is_empty():
		print("TOUCH_AUTOTEST_PASS dist=", desp.length())
	else:
		print("TOUCH_AUTOTEST_FAIL fallos=", fallos)
	get_tree().quit(0 if fallos.is_empty() else 1)
