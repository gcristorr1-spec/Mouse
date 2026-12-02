extends Node

func snap(nombre: String) -> void:
	await get_tree().create_timer(0.4).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://capturas/" + nombre)
	print("CAPTURA ", nombre, " ", img.get_size())

func _ready() -> void:
	# Menú
	var menu = load("res://menu.tscn").instantiate()
	add_child(menu)
	await snap("menu.png")
	menu.queue_free()
	await get_tree().create_timer(0.3).timeout
	# Mundo 1 jugando
	Juego.nueva_partida()
	Juego.mundo_actual = 1
	var nivel = load("res://nivel.tscn").instantiate()
	add_child(nivel)
	await get_tree().create_timer(1.5).timeout
	await snap("mundo1_hud.png")
	# Pausa
	var ev := InputEventAction.new()
	ev.action = "pausa"
	ev.pressed = true
	Input.parse_input_event(ev)
	await snap("pausa.png")
	var ev2 := InputEventAction.new()
	ev2.action = "pausa"
	ev2.pressed = true
	Input.parse_input_event(ev2)
	await get_tree().create_timer(0.3).timeout
	# Dragón en pantalla (posicionamiento solo para la foto)
	var jugador = get_tree().get_first_node_in_group("jugador")
	jugador.global_position = Vector2(nivel.get("arena_x") + 60, 230)
	await get_tree().create_timer(1.2).timeout
	await snap("dragon1.png")
	# Tarjeta del escudo
	nivel._on_dragon_derrotado()
	await snap("tarjeta_escudo.png")
	get_tree().quit()
