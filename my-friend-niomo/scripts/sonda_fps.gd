extends Node3D
## SONDA RED FPS (v1.2) — la red de seguridad de fotogramas debe SOLTAR
## carga sola cuando el equipo no da la talla. En esta VM el raster es
## por CPU (llvmpipe, ~2 fps): el escenario perfecto para verla actuar.
## Se instancia el juego en modo REAL (sin captura_modo: la red está
## activa) y se espera a que suba de escalón: nivel >= 1 con las
## partículas reducidas y, si el castigo sigue, escala menor y glow
## apagado en el escalón 3.
## Uso: xvfb-run godot --path . escenas/sonda_fps.tscn

var _juego: Node
var _t := 0.0
var _listo := false

func _ready() -> void:
	_juego = load("res://escenas/juego.tscn").instantiate()
	add_child(_juego)
	print("FPSNET suelo_bajo=", _juego._suelo_bajo, " calidad=", _juego.calidad,
		" red_activa=", _juego.red_fps_activa)

func _process(delta: float) -> void:
	if _listo:
		return
	_t += delta
	if _t > 6.0 and int(_juego.nivel_seguridad_fps) >= 1:
		_listo = true
		var esc := get_viewport().scaling_3d_scale
		print("FPSNET nivel=", _juego.nivel_seguridad_fps,
			" escala=", esc, " mult_clima=", _juego._mult_clima(),
			" glow=", _juego._we.environment.glow_enabled)
		var ok: bool = _juego._mult_clima() < 1.0
		if int(_juego.nivel_seguridad_fps) >= 2:
			ok = ok and esc <= 0.75
		print("SONDA_FPS FIN ", "OK" if ok else "FALLO")
		get_tree().quit(0 if ok else 1)
	elif _t > 40.0:
		_listo = true
		print("FPSNET nivel=", _juego.nivel_seguridad_fps, " (no subió en 40 s)")
		print("SONDA_FPS FIN FALLO")
		get_tree().quit(1)
