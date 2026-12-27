extends Node
## Captura intro determinista por tiempos + menú, para video muestra.
var escena: Node
func _ready() -> void:
	escena = load("res://escenas/juego.tscn").instantiate()
	add_child(escena)
	await get_tree().create_timer(1.0).timeout
	escena.calidad = "ALTA"
	escena._aplicar_calidad()
	escena.set_process(false)  # tiempo determinista, sin auto-fin
	DirAccess.make_dir_recursive_absolute("/tmp/intro_frames")
	var i := 0
	var t := 0.0
	while t <= 6.5:
		escena.estado = "intro"
		escena._aplicar_intro(t)
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("/tmp/intro_frames/f%03d.png" % i)
		if absf(t - 1.6) < 0.06:
			get_viewport().get_texture().get_image().save_png("/home/hatch/workspace/your_files/vagon0-intro-neon.png")
		if absf(t - 3.4) < 0.06:
			get_viewport().get_texture().get_image().save_png("/home/hatch/workspace/your_files/vagon0-intro-tren.png")
		i += 1
		t += 0.1
	escena._terminar_intro()
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/intro_frames/f%03d.png" % i)
	get_viewport().get_texture().get_image().save_png("/home/hatch/workspace/your_files/vagon0-menu.png")
	print("CAPTURA INTRO frames=", i + 1, " estado=", escena.estado)
	get_tree().quit()
