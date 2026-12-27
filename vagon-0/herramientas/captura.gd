extends Node
var escena: Node
func _ready() -> void:
	escena = load("res://escenas/juego.tscn").instantiate()
	add_child(escena)
	await get_tree().create_timer(1.2).timeout
	escena.calidad = "ALTA"
	escena._aplicar_calidad()
	escena._empezar()
	var tomas := [
		["vagon1", Vector3(0, 0.05, 4.6), 0.0, -0.03],
		["dormidos", Vector3(0.25, 0.05, 0.6), 0.55, -0.08],
		["rostros", Vector3(0.55, -0.28, -0.35), 2.95, 0.06],
		["llave", Vector3(0, 0.05, -2.2), 0.0, -0.03],
		["maletin", Vector3(0, 0.05, -4.4), 0.0, -0.03],
		["despertar", Vector3(0.55, -0.28, -0.35), 2.95, 0.06],
		["carta", Vector3(0, 0.05, 2.2), 0.0, -0.03],
		["piscina", Vector3(0, 0.05, -13.2), 0.0, -0.05],
		["monstruo", Vector3(0, 0.05, -19.2), 0.25, 0.02],
		["vagon3", Vector3(0, 0.05, -34.6), 0.0, -0.05],
		["rostros3", Vector3(0.55, -0.28, -40.75), 2.95, 0.06],
		["foto", Vector3(0, 0.05, -42.6), 0.0, -0.03],
		["clave", Vector3(0, 0.05, -48.9), 0.0, 0.0],
		["vagon0", Vector3(0, 0.05, -54.5), 0.0, -0.03],
		["viejo", Vector3(0, 0.05, -64.0), 0.0, -0.04],
	]
	# abrir puerta y forzar agua roja/monstruos para la foto
	escena.puerta_abierta = true
	escena.puerta_col.disabled = true
	escena.puerta1.position.x = -1.05
	escena.puerta3_abierta = true
	escena.puerta3_col.disabled = true
	escena.puerta3.position.x = -1.15
	escena.clave_abierta = true
	escena.puerta0_col.disabled = true
	escena.puerta0.position.x = -1.1
	escena.luz_on = true
	escena.linterna.light_energy = 2.2
	for t in tomas:
		escena.jugador.global_position = t[1]
		escena.yaw = t[2]
		escena.pitch = t[3]
		escena.jugador.rotation.y = t[2]
		escena.cabeza.rotation.x = t[3]
		if t[0] == "llave":
			escena._mostrar_objeto("res://textures/llave_grande.png", "¡Una llave!  ·  toca para guardarla")
			escena.lbl_inventario.text = "🔑"
		elif t[0] == "maletin":
			escena._mostrar_objeto("res://textures/maletin_abierto.png", "¡Dentro hay una nota!")
		elif t[0] == "despertar":
			escena._despertar(2)
		elif t[0] == "carta":
			escena.estado = "nota"
			escena.img_carta.texture = load("res://textures/carta_nota1.png")
			escena.panel_nota.visible = true
			escena.panel_clave.visible = false
		elif t[0] == "foto":
			escena._mostrar_objeto("res://textures/foto_viejo_tren.png", "El viejo… junto a este tren. ¿De cuándo es esta foto?")
		elif t[0] == "clave":
			escena.estado = "clave"
			escena.clave_texto = "DESPIER"
			escena._refrescar_clave()
			escena.panel_clave.visible = true
		else:
			escena.estado = "juego"
			escena.panel_clave.visible = false
			escena.panel_nota.visible = false
			escena.panel_objeto.visible = false
		if t[0] == "monstruo" or t[0] == "piscina":
			escena.ciclo_agua = 8.0
			escena.agua_roja = 1.0
			for g in escena.garras:
				g["activa"] = 1.0
		await get_tree().create_timer(1.4).timeout
		get_viewport().get_texture().get_image().save_png("/home/hatch/workspace/your_files/vagon0-%s.png" % t[0])
		print("CAPTURA ", t[0])
	get_tree().quit()
