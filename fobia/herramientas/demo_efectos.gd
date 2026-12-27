extends SceneTree
## Demo corto de los 6 efectos: caminar el vagón 1 (geometría, PBR,
## niebla, nubes, partículas), giro rápido de mirada (desenfoque) y la
## estación. Fotogramas a /tmp/fobia-efectos-frames para ffmpeg.
func _init() -> void:
	var escena = load("res://escenas/juego.tscn").instantiate()
	root.add_child(escena)
	await create_timer(1.4).timeout
	escena.estado = "menu"
	escena._calidad = "ALTA"
	escena._aplicar_calidad("ALTA")
	escena.hud.set_modo("juego")
	escena.estado = "juego"
	escena.jugador.sentado = false
	escena.jugador.activo = false
	escena.debug_postergar_eventos()
	DirAccess.make_dir_absolute("/tmp/fobia-efectos-frames")
	var total := 300
	for i in range(total):
		var t := float(i) / float(total - 1)
		if i < 170:
			# caminar el pasillo mirando a los lados
			var k := float(i) / 169.0
			escena.jugador.global_position = Vector3(
				sin(k * 5.0) * 0.25, 0.05, 0.8 + k * 8.6)
			escena.jugador.rotation = Vector3(0, PI + sin(k * 6.5) * 0.38, 0)
			escena.jugador.pitch = -0.06 + sin(k * 9.0) * 0.07
		elif i < 215:
			# giro rápido de mirada: desenfoque de movimiento real
			var k := float(i - 170) / 44.0
			escena.jugador.global_position = Vector3(0, 0.05, 9.4)
			escena.jugador.rotation = Vector3(0,
				PI + sin(k * TAU * 1.6) * 0.85, 0)
			escena.jugador.pitch = 0.05
			if i == 192:
				await process_frame
				root.get_texture().get_image().save_png(
					"/home/hatch/workspace/your_files/fobia-efectos-despues-blur.png")
		else:
			if i == 215:
				escena.estado = "menu"
				escena.ui_parte2()
				escena.jugador.activo = false
				escena.debug_postergar_eventos()
			var k := float(i - 215) / 84.0
			escena.jugador.global_position = Vector3(
				120.0 + sin(k * 4.0) * 1.6, 0.05, -4.0 + k * 13.0)
			escena.jugador.rotation = Vector3(0, PI + sin(k * 5.0) * 0.30, 0)
			escena.jugador.pitch = 0.10
		escena.jugador.cabeza.rotation.x = escena.jugador.pitch
		escena.jugador.cabeza.position.y = 1.62
		await process_frame
		await process_frame
		var img = root.get_texture().get_image()
		img.save_png("/tmp/fobia-efectos-frames/f%04d.png" % i)
	print("DEMO_EFECTOS_OK")
	quit()
