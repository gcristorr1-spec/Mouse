extends Node
## Autotest táctil VAGÓN 0: joystick real, toques reales, sin teletransporte.
var escena: Node
var fallos: Array = []
var pasadas := 0

func ok(cond: bool, nombre: String) -> void:
	if cond:
		pasadas += 1
		print("OK  ", nombre)
	else:
		fallos.append(nombre)
		print("FALLO  ", nombre)

func toque(pos: Vector2, indice := 0, presionado := true) -> void:
	var e := InputEventScreenTouch.new()
	e.index = indice
	e.position = pos
	e.pressed = presionado
	Input.parse_input_event(e)

func arrastre(pos: Vector2, rel: Vector2, indice := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = indice
	e.position = pos
	e.relative = rel
	Input.parse_input_event(e)

func esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout

func ir_a(destino: Vector3, correr := false, limite := 14.0) -> bool:
	var p0: Vector3 = escena.jugador.global_position
	if absf(p0.x) > 0.35 and absf(destino.x) < 0.35:
		await _ir_directo(Vector3(0, 0, p0.z), correr, limite)
	return await _ir_directo(destino, correr, limite)

func _ir_directo(destino: Vector3, correr := false, limite := 14.0) -> bool:
	# joystick táctil real hacia adelante; rumbo corregido cada frame
	toque(Vector2(150, 560), 0, true)
	arrastre(Vector2(150, 465), Vector2(0, -95), 0)
	if correr:
		toque(Vector2(1030, 640), 2, true)
	var t := 0.0
	while t < limite:
		var p: Vector3 = escena.jugador.global_position
		var d := Vector3(destino.x - p.x, 0, destino.z - p.z)
		if d.length() < 0.45:
			break
		escena.yaw = atan2(-d.x, -d.z)
		await get_tree().create_timer(0.08).timeout
		t += 0.08
	toque(Vector2(150, 465), 0, false)
	if correr:
		toque(Vector2(1030, 640), 2, false)
	await esperar(0.25)
	var p2: Vector3 = escena.jugador.global_position
	return Vector2(p2.x - destino.x, p2.z - destino.z).length() < 0.95

func accion() -> void:
	toque(Vector2(1150, 530), 1, true)
	await esperar(0.15)
	toque(Vector2(1150, 530), 1, false)
	await esperar(0.3)

func _ready() -> void:
	escena = load("res://escenas/juego.tscn").instantiate()
	add_child(escena)
	await esperar(1.0)
	escena.calidad = "BAJA"
	escena._aplicar_calidad()
	Engine.time_scale = 2.5
	for p in escena.particulas: p.visible = false
	for n in escena.nubes: n["nodo"].visible = false
	ok(escena.estado == "intro", "intro inicial 0 neon")
	ok(escena.tren_intro != null and escena.neon_mats.size() >= 3, "tren y neon intro")
	toque(Vector2(640, 360), 0, true)
	await esperar(0.3)
	toque(Vector2(640, 360), 0, false)
	ok(escena.estado == "menu", "toque salta intro a menu")
	ok(escena.panel_menu.visible, "menu principal visible")
	# CALIDAD un toque = un cambio
	var cal0: String = escena.calidad
	toque(Vector2(270, 398), 1, true); await esperar(0.2); toque(Vector2(270, 398), 1, false)
	await esperar(0.5)
	ok(escena.calidad != cal0, "CALIDAD un toque cambia: " + escena.calidad)
	# SONIDO un toque apaga, otro enciende
	toque(Vector2(270, 502), 1, true); await esperar(0.2); toque(Vector2(270, 502), 1, false)
	await esperar(0.5)
	ok(not escena.sonido_on, "SONIDO un toque apaga")
	toque(Vector2(270, 502), 1, true); await esperar(0.2); toque(Vector2(270, 502), 1, false)
	await esperar(0.5)
	ok(escena.sonido_on, "SONIDO segundo toque enciende")
	ok(escena.panel_menu.get_node_or_null("BtnSalir") != null, "boton SALIR existe")
	ok(escena.dormidos.size() >= 8, "dormidos sentados: %d" % escena.dormidos.size())
	ok(escena.nubes.size() >= 10, "nubes tras cristales: %d" % escena.nubes.size())
	ok(escena.garras.size() == 5, "garras piscina: 5")
	ok(escena.tambaleo.size() >= 8, "objetos tambaleo tren: %d" % escena.tambaleo.size())
	ok(escena.particulas.size() >= 7, "particulas GPU polvo+vapor+humo monstruos")
	toque(Vector2(270, 294), 0, true)
	await esperar(0.3)
	toque(Vector2(270, 294), 0, false)
	await esperar(0.6)
	ok(escena.estado == "juego", "JUGAR inicia juego")
	# LUZ: un toque = un cambio, se mantiene, segundo toque apaga
	toque(Vector2(1200, 640), 1, true); await esperar(0.2); toque(Vector2(1200, 640), 1, false)
	await esperar(0.6)
	ok(escena.luz_on, "LUZ un toque enciende y se mantiene")
	toque(Vector2(1200, 640), 1, true); await esperar(0.2); toque(Vector2(1200, 640), 1, false)
	await esperar(0.4)
	ok(not escena.luz_on, "LUZ segundo toque apaga")
	# mirar arrastrando
	var yaw0: float = escena.yaw
	toque(Vector2(700, 300), 3, true)
	arrastre(Vector2(820, 300), Vector2(120, 0), 3)
	await esperar(0.2)
	toque(Vector2(820, 300), 3, false)
	ok(absf(escena.yaw - yaw0) > 0.2, "arrastre gira camara")
	escena.yaw = 0.0
	# colision con asientos: empujar a la izquierda no atraviesa
	var x0: float = escena.jugador.global_position.x
	toque(Vector2(150, 560), 0, true)
	arrastre(Vector2(60, 560), Vector2(-90, 0), 0)
	await esperar(1.6)
	toque(Vector2(60, 560), 0, false)
	ok(escena.jugador.global_position.x > -1.35, "colision pared no atraviesa x=%.2f" % escena.jugador.global_position.x)
	ok(escena.jugador.global_position.x < x0, "joystick mueve")
	# secuencia completa a pie
	ok(await ir_a(Vector3(0, 0, 1.1)), "llega nota1")
	await accion()
	ok(escena.estado == "nota" and escena.notas == 1, "nota1 leida")
	toque(Vector2(640, 360), 0, true); await esperar(0.2); toque(Vector2(640, 360), 0, false)
	ok(escena.estado == "juego", "cierra nota")
	ok(await ir_a(Vector3(0, 0, -3.1)), "llega llave")
	await accion()
	ok(escena.tiene_llave and escena.estado == "objeto", "llave grande en pantalla")
	toque(Vector2(640, 360), 0, true); await esperar(0.2); toque(Vector2(640, 360), 0, false)
	ok(escena.estado == "juego", "guarda llave inventario")
	ok(await ir_a(Vector3(0, 0, -5.2)), "llega maleta")
	await accion()
	ok(escena.maleta_abierta, "maleta abierta con llave")
	await esperar(2.6)
	ok(escena.notas == 2 and escena.estado == "nota", "animacion maletin abre y nota2")
	toque(Vector2(640, 360), 0, true); await esperar(0.2); toque(Vector2(640, 360), 0, false)
	ok(await ir_a(Vector3(0, 0, -7.3)), "llega nota3")
	await accion()
	ok(escena.notas == 3, "nota3 leida")
	toque(Vector2(640, 360), 0, true); await esperar(0.2); toque(Vector2(640, 360), 0, false)
	ok(await ir_a(Vector3(0, 0, -9.0)), "llega puerta")
	await accion()
	ok(escena.puerta_abierta, "puerta abre con 3 notas")
	await esperar(1.6)
	# cruzar piscina corriendo por el centro (toque CORRER + joystick)
	ok(await ir_a(Vector3(0, 0, -20), true, 16.0), "cruza mitad piscina corriendo")
	ok(escena.jugador.global_position.z < -12.0, "dentro piscina")
	ok(await ir_a(Vector3(0, 0, -32.7), true, 24.0), "llega puerta vagon 3")
	ok(escena.atrapadas == 0, "sin atrapadas corriendo por centro")
	await accion()
	ok(escena.puerta3_abierta, "puerta vagon3 abre")
	await esperar(1.6)
	ok(await ir_a(Vector3(0, 0, -40), false, 20.0), "entra vagon 3 letras")
	ok(escena.PALABRA_CLAVE == "DESPIERTA", "palabra tras asientos")
	ok(await ir_a(Vector3(0, 0, -48.9), false, 20.0), "llega pantalla claves")
	await accion()
	ok(escena.estado == "clave" and escena.panel_clave.visible, "pantalla claves abre")
	# clave incorrecta una vez (teclas tactiles reales: A en 170+47,190+40)
	for i in range(9):
		toque(Vector2(217, 230), 1, true); await esperar(0.12); toque(Vector2(217, 230), 1, false); await esperar(0.12)
	toque(Vector2(640, 526), 1, true); await esperar(0.15); toque(Vector2(640, 526), 1, false); await esperar(0.4)
	ok(not escena.clave_abierta and escena.clave_intentos == 1, "clave incorrecta rechazada")
	# clave correcta DESPIERTA tocando letras
	var letras := "ABCDEFGHIJKLMNÑOPQRSTUVWXYZ"
	for ch in "DESPIERTA":
		var i := letras.find(ch)
		var pos := Vector2(170 + (i % 9) * 106 + 47, 190 + (i / 9) * 92 + 40)
		toque(pos, 1, true); await esperar(0.12); toque(pos, 1, false); await esperar(0.12)
	ok(escena.clave_texto == "DESPIERTA", "clave escrita tactil: " + escena.clave_texto)
	toque(Vector2(640, 526), 1, true); await esperar(0.15); toque(Vector2(640, 526), 1, false); await esperar(0.6)
	ok(escena.clave_abierta and escena.estado == "juego", "clave correcta abre vagon 0")
	await esperar(1.6)
	# vagon 0 oscuro: esquivar obstaculos alternos
	ok(await ir_a(Vector3(0.7, 0, -53.0), false, 16.0), "vagon0 esquiva caja 1")
	ok(await ir_a(Vector3(-0.7, 0, -55.5), false, 16.0), "vagon0 esquiva caja 2")
	ok(await ir_a(Vector3(0.7, 0, -58.0), false, 16.0), "vagon0 esquiva caja 3")
	ok(await ir_a(Vector3(-0.7, 0, -60.5), false, 16.0), "vagon0 esquiva caja 4")
	ok(await ir_a(Vector3(0.7, 0, -63.0), false, 16.0), "vagon0 esquiva caja 5")
	ok(escena.luz_on, "linterna encendida en oscuridad")
	ok(await ir_a(Vector3(0, 0, -65.6), false, 16.0), "llega lampara del viejo")
	await accion()
	ok(escena.estado == "viejo" and escena.panel_viejo.visible, "viejo pregunta")
	# respuesta incorrecta: humo y reinicio en vagon 1
	toque(Vector2(640, 346 + 112), 1, true); await esperar(0.15); toque(Vector2(640, 346 + 112), 1, false)
	await esperar(2.2)
	ok(escena.jugador.global_position.z > 0.0 and escena.estado == "juego", "fallo: humo reinicia en vagon 1")
	ok(escena.notas == 3 and escena.clave_abierta, "conserva notas y clave tras reinicio")
	# segunda vuelta rapida a pie hasta el viejo
	ok(await ir_a(Vector3(0, 0, -9.0), true, 20.0), "vuelta: puerta 1")
	ok(await ir_a(Vector3(0, 0, -32.7), true, 30.0), "vuelta: piscina")
	ok(await ir_a(Vector3(0, 0, -40), true, 30.0), "vuelta: vagon 3")
	ok(await ir_a(Vector3(0, 0, -48.5), false, 30.0), "vuelta: pantalla claves")
	ok(await ir_a(Vector3(0.7, 0, -53.0), false, 16.0), "vuelta: vagon0 caja1")
	ok(await ir_a(Vector3(-0.7, 0, -55.5), false, 16.0), "vuelta: caja2")
	ok(await ir_a(Vector3(0.7, 0, -58.0), false, 16.0), "vuelta: caja3")
	ok(await ir_a(Vector3(-0.7, 0, -60.5), false, 16.0), "vuelta: caja4")
	ok(await ir_a(Vector3(0.7, 0, -63.0), false, 16.0), "vuelta: caja5")
	ok(await ir_a(Vector3(0, 0, -65.6), false, 16.0), "vuelta: lampara")
	await accion()
	ok(escena.estado == "viejo", "viejo pregunta otra vez")
	# respuestas correctas: ELENA(0), 03:33(1), Se tine de rojo(2)
	for op in [0, 1, 2]:
		toque(Vector2(640, 346 + op * 112), 1, true); await esperar(0.15)
		toque(Vector2(640, 346 + op * 112), 1, false); await esperar(0.5)
	ok(escena.estado == "fin" and escena.panel_fin.visible, "tres respuestas: final completo")
	print("AUTOTEST VAGON0: %d OK, %d fallos %s" % [pasadas, fallos.size(), str(fallos)])
	get_tree().quit(1 if fallos.size() > 0 else 0)
