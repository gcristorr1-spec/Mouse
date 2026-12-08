extends Node3D
## SONDA INTRO (encargo rápido de Darrin, 2026-12-08): captura UN PNG de
## la intro en el momento en que el logo completo y el crédito
## «Creado por Darrin Rojas» están en pantalla (t≈5,4 s, antes del
## fundido de salida de las 6,1 s). Salida: --salida=RUTA (defecto
## ~/workspace/your_files/intro-con-credito.png).

var _juego: Node
var _frames := 0
var _hecho := false
var _salida := "/home/hatch/workspace/your_files/intro-con-credito.png"

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--salida="):
			_salida = a.trim_prefix("--salida=")
	_juego = load("res://escenas/juego.tscn").instantiate()
	add_child(_juego)

func _process(_delta: float) -> void:
	if _hecho:
		return
	_frames += 1
	var t: float = _juego._splash_t
	if _frames % 120 == 0:
		print("SONDA_INTRO f=", _frames, " t=", t, " activa=", _juego._splash_activa)
	if (t >= 5.4 and _juego._splash_activa) or _frames > 9000:
		_hecho = true
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(_salida)
		print("INTRO_OK ", _salida, " ", img.get_size(), " t=", t)
		get_tree().quit()
