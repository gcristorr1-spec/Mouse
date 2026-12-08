extends Node3D
## SONDA PAUSA (diagnóstico v1.1): aísla el comportamiento de la pausa
## sin correr la suite 1 entera. JUGAR → pausa con el botón II →
## muestrea posición del jugador y reloj del juego durante 90 frames →
## CONTINUAR → comprueba que se reanuda.

var _juego: Node
var _t := 0
var _pos0 := Vector3.ZERO
var _reloj0 := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_juego = load("res://escenas/juego.tscn").instantiate()
	add_child(_juego)
	_juego._we.environment.glow_enabled = false
	_juego._sol.shadow_enabled = false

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

func _physics_process(_delta: float) -> void:
	_t += 1
	match _t:
		30:
			var b := _buscar_boton(_juego._hud, "JUGAR")
			_tap(b.get_global_rect().get_center())
			print("SONDA_PAUSA JUGAR pulsado")
		90:
			print("SONDA_PAUSA estado=", _juego.estado, " mundo=", _juego.mundo_actual)
			_tap(_juego._hud._btn_pausa.get_global_rect().get_center())
			print("SONDA_PAUSA tap en BtnPausa ", _juego._hud._btn_pausa.get_global_rect())
		120:
			print("SONDA_PAUSA t=120 paused=", get_tree().paused, " en_pausa=", _juego._hud.en_pausa,
				" panel_visible=", _juego._hud._panel_pausa.visible)
			_pos0 = _juego._jugador.global_position
			_reloj0 = _juego._reloj
		210:
			var pos1: Vector3 = _juego._jugador.global_position
			print("SONDA_PAUSA t=210 paused=", get_tree().paused,
				" dist=", pos1.distance_to(_pos0),
				" reloj ", _reloj0, " -> ", _juego._reloj,
				" vel=", _juego._jugador.velocity)
			var bc := _buscar_boton(_juego._hud, "CONTINUAR")
			if bc != null:
				_tap(bc.get_global_rect().get_center())
				print("SONDA_PAUSA tap en CONTINUAR")
			else:
				print("SONDA_PAUSA CONTINUAR no encontrado")
		250:
			print("SONDA_PAUSA t=250 paused=", get_tree().paused, " en_pausa=", _juego._hud.en_pausa)
			get_tree().quit(0)
