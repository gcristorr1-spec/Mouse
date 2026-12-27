extends SceneTree
## Demo corto: polillas diminutas (casi espora) orbitando la linterna.
func _init():
	var escena = load("res://escenas/juego.tscn").instantiate()
	root.add_child(escena)
	await create_timer(1.2).timeout
	escena.estado = "menu"
	escena.ui_parte2()
	escena.linterna_on = true
	escena.jugador.linterna.light_energy = 1.35
	DirAccess.make_dir_absolute("/tmp/fobia2-polillas-frames")
	var total := 240
	for i in range(total):
		var t := float(i) / float(total - 1)
		escena.jugador.global_position = Vector3(120.0 + sin(t * 3.0) * 0.4, 0.05, -2.0 + t * 10.0)
		escena.jugador.rotation = Vector3(0, PI + sin(t * 4.0) * 0.12, 0)
		escena.jugador.pitch = -0.05
		escena.jugador.cabeza.rotation.x = -0.05
		escena.linterna_on = true
		await process_frame
		await process_frame
		var img = root.get_texture().get_image()
		img.save_png("/tmp/fobia2-polillas-frames/f%04d.png" % i)
		if i == 150:
			img.save_png("/home/hatch/workspace/your_files/fobia2-polillas.png")
	print("DEMO_POLILLAS_OK")
	quit()
