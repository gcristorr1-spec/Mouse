extends SceneTree
## Capturas antes/después de los 6 efectos (misma cámara en ambas).
## Uso: godot --path . -s herramientas/captura_efectos.gd -- antes|despues
func _init() -> void:
	var sufijo := "despues"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		sufijo = args[0]
	var escena = load("res://escenas/juego.tscn").instantiate()
	root.add_child(escena)
	await create_timer(1.4).timeout
	escena.estado = "menu"
	# Calidad ALTA para la foto (si el sistema de efectos ya existe, se aplica solo)
	if escena.get("_calidad") != null:
		escena._calidad = "ALTA"
		escena._aplicar_calidad("ALTA")
	escena.hud.set_modo("juego")
	escena.estado = "juego"
	escena.jugador.sentado = false
	escena.jugador.activo = false
	escena.debug_postergar_eventos()
	var tomas := [
		["tren", Vector3(0, 0.05, 1.1), PI, -0.04],
		["ventana", Vector3(-0.25, 0.05, 4.3), PI - 0.85, 0.10],
	]
	for t in tomas:
		escena.jugador.global_position = t[1]
		escena.jugador.rotation = Vector3(0, t[2], 0)
		escena.jugador.pitch = t[3]
		escena.jugador.cabeza.rotation.x = t[3]
		escena.jugador.cabeza.position.y = 1.62
		await create_timer(1.6).timeout
		var img = root.get_texture().get_image()
		img.save_png("/home/hatch/workspace/your_files/fobia-efectos-%s-%s.png" % [sufijo, t[0]])
		print("CAPTURA_EFECTOS ", sufijo, " ", t[0])
	# desenfoque de movimiento forzado para la foto (mismo shader)
	if escena.get("efectos") != null:
		escena.jugador.global_position = Vector3(0, 0.05, 1.1)
		escena.jugador.rotation = Vector3(0, PI, 0)
		escena.efectos.debug_forzar_blur(0.9, Vector2(1, 0.2))
		await create_timer(0.9).timeout
		root.get_texture().get_image().save_png(
			"/home/hatch/workspace/your_files/fobia-efectos-%s-blur.png" % sufijo)
		escena.efectos.debug_forzar_blur(-1.0)
		print("CAPTURA_EFECTOS ", sufijo, " blur")
	# estación (parte 2)
	escena.estado = "menu"
	escena.ui_parte2()
	escena.jugador.activo = false
	escena.debug_postergar_eventos()
	escena.jugador.global_position = Vector3(120, 0.05, -4.2)
	escena.jugador.rotation = Vector3(0, PI, 0)
	escena.jugador.pitch = 0.02
	escena.jugador.cabeza.rotation.x = 0.02
	escena.jugador.cabeza.position.y = 1.62
	await create_timer(1.8).timeout
	var img2 = root.get_texture().get_image()
	img2.save_png("/home/hatch/workspace/your_files/fobia-efectos-%s-estacion.png" % sufijo)
	print("CAPTURA_EFECTOS ", sufijo, " estacion")
	quit()
