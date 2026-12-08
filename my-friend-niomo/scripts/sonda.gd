extends Node3D
## Sonda de rendimiento: mide ms por frame del juego en modo captura.

var _juego: Node
var _frames := 0
var _t0 := 0
var _t_prev := 0

func _ready() -> void:
	_t0 = Time.get_ticks_msec()
	_t_prev = _t0
	_juego = load("res://escenas/juego.tscn").instantiate()
	_juego.captura_modo = true
	add_child(_juego)
	_juego.fijar_mundo(1, Vector3(0, 0.1, 6))
	print("SONDA build ms=", Time.get_ticks_msec() - _t0)

func _process(_delta: float) -> void:
	_frames += 1
	if _frames % 60 == 0:
		var ahora := Time.get_ticks_msec()
		print("SONDA frame ", _frames, " tramo_ms=", ahora - _t_prev)
		_t_prev = ahora
	if _frames >= 300:
		get_tree().quit()
