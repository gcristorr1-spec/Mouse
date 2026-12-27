extends SceneTree
func _init():
	var escena = load("res://escenas/juego.tscn").instantiate()
	root.add_child(escena)
	await create_timer(1.2).timeout
	escena.estado = "menu"
	escena.ui_parte2()
	var tomas = [
		["estacion", Vector3(120,0.05,-4), 0.0], ["aranas", Vector3(117,0.05,0.5), 0.0],
		["murcielagos", Vector3(120,0.05,2), -0.35], ["cucarachas", Vector3(120,0.05,6), 0.5],
		["cuervos", Vector3(118,0.05,6.5), -0.2], ["polillas", Vector3(120,0.05,10), 0.0],
		["agua", Vector3(120,0.05,20), 0.0], ["rompecabezas", Vector3(120,0.05,43.5), 0.0],
		["conductor", Vector3(120,0.05,50.5), 0.0]]
	for t in tomas:
		escena.jugador.global_position = t[1]
		escena.jugador.rotation = Vector3(0, PI, 0)
		escena.jugador.pitch = t[2]
		escena.jugador.cabeza.rotation.x = t[2]
		if t[0] == "polillas":
			escena.linterna_on = true
			escena.jugador.linterna.light_energy = 2.6
		if t[0] == "agua":
			escena.parte2._agua_nivel = 0.8
		await create_timer(1.4).timeout
		var img = root.get_texture().get_image()
		img.save_png("/home/hatch/workspace/your_files/fobia2-%s.png" % t[0])
		print("CAPTURA ", t[0])
	quit()
