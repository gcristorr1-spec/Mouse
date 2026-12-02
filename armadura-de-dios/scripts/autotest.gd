extends Node

var fallos: Array = []
var nivel: Node
var jugador: Node

func ok(cond: bool, nombre: String) -> void:
	print(("PASS " if cond else "FAIL ") + nombre)
	if not cond:
		fallos.append(nombre)

func _ready() -> void:
	await get_tree().create_timer(0.5).timeout
	# (f) Guardar / cargar
	Juego.monedas = 37
	Juego.piezas["escudo"] = true
	Juego.mundo_desbloqueado = 2
	Juego.guardar()
	Juego.reiniciar_estado()
	var cargo := Juego.cargar()
	ok(cargo and Juego.monedas == 37 and Juego.piezas.get("escudo", false) == true and Juego.mundo_desbloqueado == 2, "f_guardar_cargar")
	# Mundo 1
	Juego.nueva_partida()
	Juego.mundo_actual = 1
	nivel = load("res://nivel.tscn").instantiate()
	add_child(nivel)
	await get_tree().create_timer(1.0).timeout
	jugador = get_tree().get_first_node_in_group("jugador")
	ok(jugador != null, "jugador_existe")
	# (a) derecha 1 s
	var x0: float = jugador.global_position.x
	Input.action_press("derecha")
	await get_tree().create_timer(1.0).timeout
	Input.action_release("derecha")
	ok(jugador.global_position.x - x0 > 30.0, "a_derecha_avanza (dx=%.1f)" % (jugador.global_position.x - x0))
	# (b) salto
	Input.action_press("saltar")
	await get_tree().create_timer(0.12).timeout
	Input.action_release("saltar")
	var salio := false
	for i in 20:
		await get_tree().physics_frame
		if not jugador.is_on_floor():
			salio = true
			break
	ok(salio, "b_salta_sale_del_suelo")
	for i in 90:
		await get_tree().physics_frame
		if jugador.is_on_floor():
			break
	ok(jugador.is_on_floor(), "b_vuelve_a_caer")
	# (c) caminar hasta el primer enemigo y atacar
	var enemigo: Node = null
	for e in get_tree().get_nodes_in_group("enemigo"):
		if e.get("tipo") != "murcielago":
			if enemigo == null or e.global_position.x < enemigo.global_position.x:
				enemigo = e
	var murio := false
	var t0 := Time.get_ticks_msec()
	Input.action_press("derecha")
	while Time.get_ticks_msec() - t0 < 45000:
		await get_tree().physics_frame
		if enemigo == null or not is_instance_valid(enemigo):
			murio = true
			break
		if abs(enemigo.global_position.x - jugador.global_position.x) < 34.0:
			Input.action_release("derecha")
			Input.action_press("atacar")
			await get_tree().create_timer(0.05).timeout
			Input.action_release("atacar")
			await get_tree().create_timer(0.4).timeout
			Input.action_press("derecha")
	Input.action_release("derecha")
	if enemigo != null and is_instance_valid(enemigo) and enemigo.get("muerto") == true:
		murio = true
	ok(murio, "c_enemigo_muere")
	# (d) escudo bloquea fireball
	Juego.piezas["escudo"] = true
	var corazones_antes: int = jugador.corazones
	var fb = Node2D.new()
	fb.set_script(preload("res://scripts/fireball.gd"))
	nivel.add_child(fb)
	fb.global_position = jugador.global_position + Vector2(70, -14)
	fb.velocidad = Vector2(-95, 0)
	Input.action_press("bloquear")
	await get_tree().create_timer(1.2).timeout
	Input.action_release("bloquear")
	ok(jugador.corazones == corazones_antes, "d_escudo_sin_dano")
	# (e) pausa por acción real (evento de entrada)
	var ev := InputEventAction.new()
	ev.action = "pausa"
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().create_timer(0.3).timeout
	ok(get_tree().paused, "e_pausa_on")
	var ev2 := InputEventAction.new()
	ev2.action = "pausa"
	ev2.pressed = true
	Input.parse_input_event(ev2)
	await get_tree().create_timer(0.3).timeout
	ok(not get_tree().paused, "e_pausa_off")
	# (g) bot hasta la zona del dragón
	jugador.corazones = 99
	t0 = Time.get_ticks_msec()
	var llego := false
	Input.action_press("derecha")
	var ultimo_salto := 0
	while Time.get_ticks_msec() - t0 < 90000:
		await get_tree().physics_frame
		if nivel.get("arena_activada") == true:
			llego = true
			break
		if Time.get_ticks_msec() - ultimo_salto > 1100 and jugador.is_on_floor():
			ultimo_salto = Time.get_ticks_msec()
			Input.action_press("saltar")
			await get_tree().create_timer(0.08).timeout
			Input.action_release("saltar")
		if jugador.velocity.x == 0.0 and jugador.is_on_floor():
			Input.action_press("saltar")
			await get_tree().create_timer(0.1).timeout
			Input.action_release("saltar")
	Input.action_release("derecha")
	ok(llego, "g_bot_llega_dragon (%.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	# (h) atacar al dragón reduce su vida
	var dragon = get_tree().get_first_node_in_group("dragon")
	ok(dragon != null, "dragon_existe")
	if dragon:
		var vida0: int = dragon.vida
		t0 = Time.get_ticks_msec()
		var bajo := false
		while Time.get_ticks_msec() - t0 < 60000:
			await get_tree().physics_frame
			if dragon.vida < vida0:
				bajo = true
				break
			var dx: float = dragon.global_position.x - jugador.global_position.x
			if dx > 26.0:
				Input.action_press("derecha")
				Input.action_release("izquierda")
			elif dx < -26.0:
				Input.action_press("izquierda")
				Input.action_release("derecha")
			else:
				Input.action_release("derecha")
				Input.action_release("izquierda")
				if dragon.global_position.y < jugador.global_position.y - 90.0:
					Input.action_press("saltar")
					await get_tree().create_timer(0.08).timeout
					Input.action_release("saltar")
				Input.action_press("atacar")
				await get_tree().create_timer(0.05).timeout
				Input.action_release("atacar")
				await get_tree().create_timer(0.35).timeout
			if jugador.velocity.x == 0.0 and jugador.is_on_floor() and abs(dx) > 26.0:
				Input.action_press("saltar")
				await get_tree().create_timer(0.08).timeout
				Input.action_release("saltar")
		Input.action_release("derecha")
		Input.action_release("izquierda")
		ok(bajo, "h_dragon_recibe_dano (vida %d -> %d)" % [vida0, dragon.vida])
	if fallos.is_empty():
		print("AUTOTEST_PASS")
	else:
		print("AUTOTEST_FAIL: ", fallos)
	get_tree().quit(0 if fallos.is_empty() else 1)
