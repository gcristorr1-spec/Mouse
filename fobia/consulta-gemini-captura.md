Actúas como director de fotografía de videojuegos. Este es el arnés de capturas/demo (captura.gd) de FOBIA, terror en primera persona en un tren (Godot 4.7.2). Produce 6 capturas 1280×720 (logo, despertar, cartel, apagón con linterna, oleada de ratas, maletín) y una demo jugada para --write-movie. Revísalo buscando: momentos en que la captura puede salir vacía o desenfocada (timings, la cámara no mira al sujeto, el HUD tapa lo importante), riesgos de que una espera (await) no termine, y mejoras concretas de encuadre/orden para que la demo cuente la historia en ~60 s. Responde en español, breve y concreto: lista de riesgos con su arreglo, sin reescribir el archivo entero.

===== scripts/captura.gd =====
extends Node
## CAPTURAS Y DEMO DE FOBIA (arnés de presentación — excluido del APK).
## Modos por argumentos de usuario:
##   (sin args)  → 6 capturas PNG 1280×720 en ~/workspace/your_files/
##   -- demo     → secuencia jugada pensada para --write-movie
## Las capturas usan la API del juego (como el arnés de Jeshua: las
## interacciones de VERIFICACIÓN las prueba el autotest por tacto real;
## esto es presentación).

var juego: Node
const DIR := "/home/hatch/workspace/your_files/"

func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _foto(nombre: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(DIR + nombre)
	print("FOTO ", nombre, " ", img.get_size())

func _mirar_a(jug, punto: Vector3) -> void:
	var ojos: Vector3 = jug.posicion_ojos()
	var dir := punto - ojos
	jug.rotation.y = atan2(-dir.x, -dir.z)
	jug.pitch = clampf(atan2(dir.y, Vector2(dir.x, dir.z).length()), -1.35, 1.35)
	jug.cabeza.rotation.x = jug.pitch

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	await _espera(0.5)
	var escena: PackedScene = load("res://escenas/juego.tscn")
	juego = escena.instantiate()
	add_child(juego)
	if "demo" in args:
		await _demo()
	else:
		await _capturas()
	get_tree().quit(0)

func _capturas() -> void:
	var jug = juego.jugador
	# 1 · INTRO DEL LOGO (humo + garras, ~3 s del logo)
	await _espera(3.1)
	await _foto("fobia-cap-logo.png")
	juego.saltar_intro()
	await _espera(0.4)
	# 2 · EL DESPERTAR (párpados a medio abrir, luz agonizante)
	juego.ui_jugar()
	await _espera(1.5)
	await _foto("fobia-cap-despertar.png")
	juego.saltar_intro()
	await _espera(0.5)
	# 3 · EL CARTEL Y SU ACERTIJO (conocimiento leído: el orden en el HUD)
	jug.global_position = Vector3(-0.25, 0, 3.6)
	_mirar_a(jug, Vector3(1.385, 1.45, 1.5))
	await _espera(0.4)
	juego._leer_cartel(0)
	await _espera(0.4)
	await _foto("fobia-cap-cartel.png")
	# 4 · APAGÓN + LINTERNA DEL MÓVIL (2 %)
	juego.debug_acelerar_apagon()
	var t := 0.0
	while not juego.en_apagon_activo() and t < 4.0:
		await _espera(0.25)
		t += 0.25
	juego.ui_luz()
	jug.global_position = Vector3(0, 0, 6.0)
	_mirar_a(jug, Vector3(0.4, 1.0, 12.0))
	await _espera(0.5)
	await _foto("fobia-cap-apagon.png")
	juego.ui_luz()
	juego._t_apagon_rest = 0.1
	await _espera(0.5)
	# 5 · OLEADA DE RATAS (ojos rojos en la oscuridad del pasillo)
	juego.debug_postergar_eventos()
	juego._soltar_rata(Vector3(0.3, 0.25, 9.6))
	juego._soltar_rata(Vector3(-0.5, 0.25, 10.4))
	juego._soltar_rata(Vector3(0.1, 0.25, 11.0))
	jug.global_position = Vector3(0, 0, 6.2)
	_mirar_a(jug, Vector3(0.1, 0.3, 10.2))
	await _espera(0.9)
	await _foto("fobia-cap-ratas.png")
	for r in get_tree().get_nodes_in_group("rata"):
		r.queue_free()
	juego._ratas_vivas = 0
	# 6 · EL MALETÍN (con un cartucho guardado para que se vea la retícula)
	juego.agregar_item("cartucho", 1)
	juego.ui_maletin()
	await _espera(0.6)
	await _foto("fobia-cap-maletin.png")
	juego.ui_maletin()
	print("CAPTURAS_FIN")

func _demo() -> void:
	# Secuencia para --write-movie (fps fijo): logo → menú → despertar →
	# pasillo → cartel → dos disparos → apagón y linterna → ratas a
	# palos → maletín → puerta abierta y cruce al vagón 2.
	var jug = juego.jugador
	var palanca = juego.hud.palanca
	await _espera(4.6)  # logo completo (humo y garras)
	juego.saltar_intro()
	await _espera(1.6)  # menú
	juego.ui_jugar()
	await _espera(1.6)  # ojos abriéndose
	juego.saltar_intro()
	await _espera(0.4)
	# caminar por el pasillo hacia el cartel
	palanca._objetivo = Vector2(0, -1)
	await _espera(2.2)
	palanca._objetivo = Vector2.ZERO
	_mirar_a(jug, Vector3(1.385, 1.45, 1.5))
	await _espera(1.2)
	juego._leer_cartel(0)
	await _espera(1.6)
	# dos disparos de la secuencia (botones 1 y 0 del vagón 1)
	for simbolo in [1, 0]:
		var pos: Vector3 = juego.boton_pos(0, simbolo)
		jug.global_position = Vector3(0, 0, pos.z)
		_mirar_a(jug, pos)
		await _espera(0.5)
		juego.ui_honda()
		await _espera(1.1)
	# apagón y linterna
	juego.debug_acelerar_apagon()
	var t := 0.0
	while not juego.en_apagon_activo() and t < 4.0:
		await _espera(0.25)
		t += 0.25
	juego.ui_luz()
	await _espera(2.4)
	juego.ui_luz()
	juego._t_apagon_rest = 0.1
	await _espera(0.6)
	# ratas: el tren «se para» y suben; a palos
	juego.debug_parada_tren()
	t = 0.0
	while juego.ratas_vivas() == 0 and t < 5.0:
		await _espera(0.3)
		t += 0.3
	for i in range(6):
		var mejor: Node3D = null
		var mejor_d := 1e9
		for r in get_tree().get_nodes_in_group("rata"):
			var d: float = (r as Node3D).global_position.distance_to(jug.global_position)
			if d < mejor_d:
				mejor_d = d
				mejor = r
		if mejor:
			_mirar_a(jug, mejor.global_position + Vector3(0, 0.2, 0))
			if mejor_d < 2.1:
				juego.ui_palo()
		await _espera(0.55)
	# maletín
	juego.agregar_item("cartucho", 1)
	juego.ui_maletin()
	await _espera(2.0)
	juego.ui_maletin()
	await _espera(0.3)
	# la puerta se abre y se cruza al vagón 2
	juego._abrir_puerta(0)
	await _espera(1.4)
	jug.global_position = Vector3(0, 0, 9.0)
	jug.rotation.y = PI
	jug.pitch = 0.0
	jug.cabeza.rotation.x = 0.0
	palanca._objetivo = Vector2(0, -1)
	await _espera(2.6)
	palanca._objetivo = Vector2.ZERO
	await _espera(0.6)
	print("DEMO_FIN")
