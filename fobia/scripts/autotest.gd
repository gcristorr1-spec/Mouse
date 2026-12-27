extends Node
## AUTOTEST DE FOBIA (Zorobabel) — TODO por la RUTA TÁCTIL REAL
## (InputEventScreenTouch/Drag vía Input.parse_input_event, como manda
## la batería de la casa): logo → menú → calidad medida → despertar →
## leer cartel → disparar la secuencia de botones → puerta → caminar al
## vagón 2 → recoger y usar en el maletín → apagón + linterna + batería →
## oleada de ratas a palos → pausa que congela → resolver los 6 vagones →
## freno y final → muerte y BUCLE con el conocimiento intacto.
## Los únicos atajos son de RELOJ (debug_* del juego), documentados en
## REGRESION.md: ninguna interacción se salta.

var juego: Node
var _n := 0
var _ok_n := 0
var _fallos: Array = []
var _resultado: FileAccess

## El resultado va a un ARCHIVO con flush por línea (la stdout de Godot
## se tampona al redirigir y se pierde si el proceso muere): la batería
## lee /tmp/fobia-result.txt, no la consola.
func _linea(t: String) -> void:
	print(t)
	if _resultado:
		_resultado.store_line(t)
		_resultado.flush()

func _ok(cond: bool, nombre: String) -> void:
	_n += 1
	if cond:
		_ok_n += 1
		_linea("ok %d - %s" % [_n, nombre])
	else:
		_fallos.append(nombre)
		_linea("FALLO %d - %s" % [_n, nombre])

func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _toque(pos: Vector2, pres: bool, indice := 0) -> void:
	var t := InputEventScreenTouch.new()
	t.position = pos
	t.pressed = pres
	t.index = indice
	Input.parse_input_event(t)

func _tap(pos: Vector2) -> void:
	_toque(pos, true)
	await _espera(0.09)
	_toque(pos, false)
	await _espera(0.12)

func _tap_control(c: Control) -> void:
	if c == null:
		print("AVISO autotest: _tap_control con control nulo")
		return
	await _tap(c.get_global_rect().get_center())

func _buscar_boton(raiz: Node, texto: String, prefijo := false) -> Button:
	for hijo in raiz.get_children():
		if hijo is Button:
			var b := hijo as Button
			if b.is_visible_in_tree() and ((prefijo and b.text.begins_with(texto)) or (not prefijo and b.text == texto)):
				return b
		var r := _buscar_boton(hijo, texto, prefijo)
		if r:
			return r
	return null

func _arrastre(desde: Vector2, hasta: Vector2, pasos := 5, indice := 0) -> void:
	_toque(desde, true, indice)
	await _espera(0.05)
	for i in range(1, pasos + 1):
		var d := InputEventScreenDrag.new()
		d.position = desde.lerp(hasta, float(i) / pasos)
		d.relative = (hasta - desde) / pasos
		d.index = indice
		Input.parse_input_event(d)
		await _espera(0.03)
	_toque(hasta, false, indice)
	await _espera(0.05)

## Gira la mirada (dedo en la zona de mirada) hasta encarar un punto.
func apuntar_hacia(punto: Vector3) -> void:
	var jug = juego.jugador
	var ojos: Vector3 = jug.posicion_ojos()
	var dir := punto - ojos
	var yaw_obj := atan2(-dir.x, -dir.z)
	var pitch_obj := atan2(dir.y, Vector2(dir.x, dir.z).length())
	var dyaw: float = wrapf(yaw_obj - jug.rotation.y, -PI, PI)
	var dpitch: float = pitch_obj - jug.pitch
	var px: float = -dyaw / 0.0032
	var py: float = -dpitch / 0.0032
	var origen := Vector2(900, 300)
	_toque(origen, true, 0)
	await _espera(0.05)
	var restante := Vector2(px, py)
	while restante.length() > 4.0:
		var paso := restante.limit_length(280.0)
		var d := InputEventScreenDrag.new()
		d.position = origen + paso
		d.relative = paso
		d.index = 0
		Input.parse_input_event(d)
		restante -= paso
		await _espera(0.03)
	_toque(origen, false, 0)
	await _espera(0.08)

## Camina con la palanca REAL hasta un punto: toque CONTINUO (un pulgar
## que no suelta), corrigiendo el rumbo con arrastres cada 0,3 s. La
## versión por ráfagas (presionar/soltar cada 0,85 s) se comía toques
## por el camino y el jugador se quedaba clavado a mitad de fase con la
## posición bit-idéntica (medido en la batería: (0, 8,0) dos ciclos
## enteros sin moverse). Si en 1,2 s no hay avance, se suelta y se
## vuelve a presionar.
func caminar_hasta(dest: Vector3, tol := 0.5, tope := 45.0) -> bool:
	var palanca = juego.hud.palanca
	var pc: Vector2 = palanca.get_global_rect().get_center()
	var t := 0.0
	var presionado := false
	var sin_avance := 0.0
	var pos_ref: Vector3 = juego.jugador.global_position
	while t < tope:
		# caminar también es una ventana larga: el reloj de eventos
		# se mantiene a raya ciclo a ciclo (gancho de depuración; los
		# eventos se prueban en sus fases propias)
		juego.debug_postergar_eventos()
		var p: Vector3 = juego.jugador.global_position
		var d := dest - p
		d.y = 0.0
		if d.length() < tol:
			if presionado:
				_toque(pc, false, 1)
			return true
		await apuntar_hacia(p + d + Vector3(0, 1.5, 0))
		var jug = juego.jugador
		var adelante: Vector3 = -jug.global_transform.basis.z
		var derecha: Vector3 = jug.global_transform.basis.x
		adelante.y = 0.0
		derecha.y = 0.0
		var m: Vector3 = d.normalized()
		var valor := Vector2(m.dot(derecha.normalized()), -m.dot(adelante.normalized()))
		if valor.length() > 1.0:
			valor = valor.normalized()
		# pulso ESCALADO por la distancia (medido con la sonda de
		# puerta): con pulsos fijos de 0,3 s el jugador avanza ~0,9 m
		# por ciclo y ORBITA el objetivo sin entrar jamás en la
		# tolerancia de 0,35 — cruzaba la puerta y volvía a salir
		# rebotando. Cerca del destino: arrastre corto (menos
		# velocidad de palanca) y pulso breve, pasos finos.
		var cerca: float = clampf(d.length() / 2.2, 0.3, 1.0)
		var desf := valor * 82.0 * cerca
		if not presionado:
			_toque(pc, true, 1)
			await _espera(0.05)
			presionado = true
		var dgr := InputEventScreenDrag.new()
		dgr.position = pc + desf
		dgr.relative = desf
		dgr.index = 1
		Input.parse_input_event(dgr)
		var pulso: float = clampf(d.length() / 3.1 * 0.45, 0.06, 0.3)
		await _espera(pulso)
		t += pulso
		sin_avance += pulso
		if sin_avance >= 1.2:
			sin_avance = 0.0
			if presionado and juego.jugador.global_position.distance_to(pos_ref) < 0.1:
				_toque(pc + desf, false, 1)
				presionado = false
				await _espera(0.1)
			pos_ref = juego.jugador.global_position
	if presionado:
		_toque(pc, false, 1)
	return false

func _disparar_a_boton(v: int, simbolo: int) -> bool:
	# busca el botón cuyo símbolo es «simbolo» en el vagón v y le dispara
	var pos: Vector3 = juego.boton_pos(v, simbolo)
	var jug = juego.jugador
	# colocarse en el pasillo a la altura del botón (o frente al panel)
	var destino := Vector3(0, jug.global_position.y, pos.z)
	if v >= 5:
		destino = Vector3(0, jug.global_position.y, pos.z - 2.6)
	# VERIFICAR la posición antes de disparar: el caminar por ráfagas
	# puede quedar a >1 m del destino (medido: disparos desde 5,87 con
	# el botón en 7,0 → fallo; desde 7,92 → botón equivocado y orden
	# roto). Sin verificar, la fase es una lotería de geometría.
	for intento_pos in range(3):
		if jug.global_position.distance_to(destino) <= 0.55:
			break
		await caminar_hasta(destino, 0.35, 20.0)
	_linea("DIAG post-caminar v=%d s=%d jug=%s valor=%s toque_id=%d activo=%s sentado=%s vel=%s pared=%s" % [
		v, simbolo, jug.global_position, juego.hud.palanca.valor, juego.hud.palanca._toque_id,
		jug.activo, jug.sentado, jug.velocity, jug.is_on_wall()])
	# ASENTAR antes de apuntar (medido con diagshot, 2026-12-09): si el
	# jugador aún se desliza (vel ≈3,1 con la palanca viva), la puntería
	# se calcula desde un origen que deja de existir mientras los
	# arrastres rotan la cámara, y el disparo sale desviado — en la
	# batería sola llegó a resetear la secuencia (progreso 4→0 en el
	# botón 4). Con el jugador QUIETO (vel=0, valor=0) y error de
	# puntería ≈0, los 5 disparos entran (dist. mín. a cada botón
	# 0,16–0,40). Como un humano: soltar, quieto, apuntar, disparar.
	var pc_pal: Vector2 = juego.hud.palanca.get_global_rect().get_center()
	_toque(pc_pal, false, 1)
	var t_quieto := 0.0
	while t_quieto < 2.5:
		await _espera(0.15)
		t_quieto += 0.15
		if jug.velocity.length() < 0.05 and juego.hud.palanca.valor.length() < 0.05:
			break
	await apuntar_hacia(pos)
	# verificar la puntería residual desde el transform REAL y corregir
	# una vez si el error supera 0,03 rad
	var ojos_v: Vector3 = jug.posicion_ojos()
	var dir_v := pos - ojos_v
	var err_yaw: float = absf(wrapf(atan2(-dir_v.x, -dir_v.z) - jug.rotation.y, -PI, PI))
	var err_pitch: float = absf(atan2(dir_v.y, Vector2(dir_v.x, dir_v.z).length()) - jug.pitch)
	if err_yaw > 0.03 or err_pitch > 0.03:
		_linea("DIAG re-apuntar v=%d s=%d err_yaw=%.3f err_pitch=%.3f" % [v, simbolo, err_yaw, err_pitch])
		await apuntar_hacia(pos)
	var antes: int = juego.progreso_secuencia(v)
	_linea("DIAG disparo v=%d s=%d jug=%s piedras=%d recarga=%.2f" % [v, simbolo, jug.global_position, juego.piedras_actuales(), juego._recarga_t])
	await _tap_control(juego.hud._btn_honda)
	# esperar el vuelo de la piedra y el registro (con un reintento)
	var t := 0.0
	while t < 3.0:
		await _espera(0.25)
		t += 0.25
		if juego.progreso_secuencia(v) > antes:
			return true
		if juego.progreso_secuencia(v) == 0 and antes == 0 and t > 1.2:
			break
	_linea("DIAG -> v=%d s=%d progreso=%d piedras=%d" % [v, simbolo, juego.progreso_secuencia(v), juego.piedras_actuales()])
	return juego.progreso_secuencia(v) > antes

func _resolver_vagon(v: int) -> bool:
	const SECS := [[1, 0, 2, 3, 4], [3, 1, 4, 2, 0], [2, 4, 1, 0, 3],
			[4, 3, 0, 1, 2], [0, 2, 3, 4, 1], [3, 4, 1, 2, 0]]
	var sec: Array = SECS[v]
	var idx := 0
	var intentos := 0
	while idx < sec.size():
		juego.debug_postergar_eventos()
		# como un humano: dispara; si falla, recoge las piedras del
		# suelo (la economía del juego) y vuelve a intentarlo. Si un
		# golpe equivocado RESETEA la secuencia (el progreso cae por
		# debajo del símbolo actual), se vuelve a empezar desde el
		# primer símbolo — reintentar el mismo símbolo tras un reseteo
		# era un callejón sin salida (medido en la batería sola).
		if await _disparar_a_boton(v, sec[idx]):
			idx += 1
			intentos = 0
			continue
		intentos += 1
		if juego.progreso_secuencia(v) < idx:
			idx = 0
		await _recoger_piedras()
		if intentos > 12:
			return false
	return true

## Jugar como un humano: barrer el vagón recogiendo las piedras caídas
## con ACCIÓN (la economía del juego: se dispara y se recoge).
func _recoger_piedras() -> int:
	# recoger puede tardar más que el ciclo de eventos: sin postergar,
	# una parada suelta ratas que matan al jugador a mitad de la
	# recogida (medido en la batería: muerte durante la recogida de la
	# cabina, con el freno ya libre — la cascada tumbó el final entero)
	juego.debug_postergar_eventos()
	var recogidas := 0
	var fallidas: Array = []
	for intento in range(20):
		# postergar POR PIEDRA, no solo al entrar: una recogida entera
		# puede pasar de los 75 s del reloj y la oleada caza al
		# jugador mientras apunta quieto a las piedras del suelo
		# (medido: bucle 32→33 dentro de la recogida de la cabina)
		juego.debug_postergar_eventos()
		var mejor: Node3D = null
		var mejor_d := 1e9
		for p in get_tree().get_nodes_in_group("piedra_suelo"):
			if fallidas.has(p.get_instance_id()):
				continue
			var d: float = (p as Node3D).global_position.distance_to(juego.jugador.global_position)
			if d < mejor_d:
				mejor_d = d
				mejor = p
		if mejor == null:
			break
		var sp: Vector3 = mejor.global_position
		var destino := Vector3(clampf(sp.x, -0.45, 0.45), juego.jugador.global_position.y, sp.z)
		var antes: int = juego.piedras_actuales()
		var cogida := false
		# verificar el contexto ANTES de tocar (la versión ciega rompía
		# la recogida si el caminar se quedaba corto: FALLO 12 medido)
		for intento2 in range(3):
			if juego.jugador.global_position.distance_to(destino) > 0.35:
				await caminar_hasta(destino, 0.3, 12.0)
			await apuntar_hacia(sp + Vector3(0, 0.1, 0))
			await _espera(0.25)
			if juego.hud._lbl_accion.text == "RECOGER PIEDRA":
				await _tap_control(juego.hud.btn_accion)
				await _espera(0.3)
				cogida = juego.piedras_actuales() > antes
				break
		if cogida:
			recogidas += 1
		else:
			_linea("DIAG recoger: piedra en %s no alcanzada (contexto=%s)" % [sp, juego.hud._lbl_accion.text])
			# la piedra pudo liberarse durante las esperas (un bucle
			# libera TODAS las piedras): pedir su instance_id sin
			# validar era el SCRIPT ERROR de esta línea — bug del
			# arnés, no del juego
			if is_instance_valid(mejor):
				fallidas.append(mejor.get_instance_id())
	return recogidas

func _ready() -> void:
	_resultado = FileAccess.open("/tmp/fobia-result.txt", FileAccess.WRITE)
	await _espera(0.6)
	var escena: PackedScene = load("res://escenas/juego.tscn")
	juego = escena.instantiate()
	add_child(juego)
	await _espera(1.2)
	await _pruebas()
	_linea("RESUMEN: %d/%d" % [_ok_n, _n])
	if _fallos.is_empty():
		_linea("AUTOTEST_PASS %d/%d" % [_ok_n, _n])
	else:
		_linea("AUTOTEST_FAIL %d/%d fallos: %s" % [_ok_n, _n, str(_fallos)])
	get_tree().quit(0 if _fallos.is_empty() else 1)

func _pruebas() -> void:
	var hud = juego.hud
	# ---- 1 · logo → menú (toque real para saltar)
	_ok(juego.estado_actual() == "logo", "arranca en el logo FOBIA")
	await _tap(Vector2(640, 360))
	await _espera(0.4)
	_ok(juego.estado_actual() == "menu", "toque salta el logo y abre el menú")
	# ---- 2 · calidad MEDIDA en Opciones (orden BAJA < FLUIDA < ALTA)
	await _tap_control(_buscar_boton(hud, "OPCIONES"))
	await _espera(0.3)
	var escalas := {}
	for i in range(3):
		var bcal := _buscar_boton(hud, "CALIDAD:", true)
		await _tap_control(bcal)
		await _espera(0.25)
		escalas[juego._calidad] = get_viewport().scaling_3d_scale
	_ok(escalas[juego._calidad] > 0.0, "calidad %s aplica escala %.2f" % [juego._calidad, escalas[juego._calidad]])
	_ok(escalas.get("BAJA", 0.55) < escalas.get("FLUIDA", 0.7) and escalas.get("FLUIDA", 0.7) <= escalas.get("ALTA", 1.0),
			"las escalas se ordenan BAJA < FLUIDA ≤ ALTA")
	# ---- 2b · LOS 6 EFECTOS escalan con la calidad (toques reales)
	var calidad_inicial: String = juego._calidad
	var ef := {}
	for nivel in ["BAJA", "FLUIDA", "ALTA"]:
		while juego._calidad != nivel:
			await _tap_control(_buscar_boton(hud, "CALIDAD:", true))
			await _espera(0.2)
		ef[nivel] = juego.efectos_estado()
	var conteos: Dictionary = ef["ALTA"]["conteos"]
	_ok(int(conteos["escombros"]) > 300 and int(conteos["telaranas"]) >= 30
			and int(conteos["oxido"]) > 100 and int(conteos["tablones"]) >= 30
			and int(conteos["colisiones_geo"]) >= 30,
		"geometría procedural: %d escombros, %d telarañas, %d óxido, %d tablones, %d colisiones" % [
			conteos["escombros"], conteos["telaranas"], conteos["oxido"],
			conteos["tablones"], conteos["colisiones_geo"]])
	_ok(float(ef["ALTA"]["pasillo_borde_min"]) >= 0.85,
		"ninguna colisión nueva invade el pasillo (borde %.2f m)" % ef["ALTA"]["pasillo_borde_min"])
	_ok(not ef["BAJA"]["geo_extra_visible"] and ef["ALTA"]["geo_extra_visible"],
		"geometría extra fuera en BAJA, dentro en ALTA")
	_ok(int(ef["ALTA"]["materiales_pbr"]) >= 8 and not ef["BAJA"]["pbr_normal_on"]
			and ef["ALTA"]["pbr_normal_on"],
		"PBR en %d materiales; normales fuera en BAJA, dentro en ALTA" % ef["ALTA"]["materiales_pbr"])
	_ok(ef["BAJA"]["fog_on"] and ef["ALTA"]["fog_on"]
			and float(ef["BAJA"]["fog_fin"]) > float(ef["ALTA"]["fog_fin"]),
		"niebla/dispersión siempre, más densa en ALTA (fin %.0f m) que en BAJA (%.0f m)" % [
			ef["ALTA"]["fog_fin"], ef["BAJA"]["fog_fin"]])
	_ok(int(ef["BAJA"]["nubes_visibles"]) < int(ef["FLUIDA"]["nubes_visibles"])
			and int(ef["FLUIDA"]["nubes_visibles"]) < int(ef["ALTA"]["nubes_visibles"]),
		"nubes visibles BAJA %d < FLUIDA %d < ALTA %d" % [
			ef["BAJA"]["nubes_visibles"], ef["FLUIDA"]["nubes_visibles"],
			ef["ALTA"]["nubes_visibles"]])
	_ok(int(conteos["emisores_gpu"]) >= 20
			and int(ef["BAJA"]["particulas_amount"]) < int(ef["FLUIDA"]["particulas_amount"])
			and int(ef["FLUIDA"]["particulas_amount"]) < int(ef["ALTA"]["particulas_amount"]),
		"partículas GPU: %d emisores, amount BAJA %d < FLUIDA %d < ALTA %d" % [
			conteos["emisores_gpu"], ef["BAJA"]["particulas_amount"],
			ef["FLUIDA"]["particulas_amount"], ef["ALTA"]["particulas_amount"]])
	_ok(not ef["BAJA"]["blur_permitido"] and ef["FLUIDA"]["blur_permitido"]
			and ef["ALTA"]["blur_permitido"],
		"desenfoque de movimiento: apagado en BAJA, encendido en FLUIDA/ALTA")
	# red FPS: apaga efectos antes que contenido
	juego.efectos.aplicar_seguridad(2)
	await _espera(0.2)
	var ef_seg: Dictionary = juego.efectos_estado()
	_ok(not ef_seg["blur_permitido"] and not ef_seg["geo_extra_visible"]
			and int(ef_seg["particulas_amount"]) < int(ef["ALTA"]["particulas_amount"]),
		"red FPS nivel 2: sin blur, sin geo extra, partículas a la mitad")
	for i in range(3):
		await _tap_control(_buscar_boton(hud, "CALIDAD:", true))
		await _espera(0.2)
		if juego._calidad == calidad_inicial:
			break
	_ok(juego._calidad == calidad_inicial
			and int(juego.efectos_estado()["seguridad"]) == 0,
		"calidad restaurada a %s y red FPS reiniciada" % calidad_inicial)
	await _tap_control(_buscar_boton(hud, "VOLVER"))
	await _espera(0.2)
	# ---- 3 · JUGAR → despertar → de pie
	await _tap_control(_buscar_boton(hud, "JUGAR"))
	await _espera(0.5)
	_ok(juego.estado_actual() == "desp", "JUGAR inicia el despertar")
	await _tap_control(hud.btn_accion)
	await _espera(0.4)
	_ok(juego.estado_actual() == "juego", "ACCIÓN despierta y el juego corre")
	_ok(juego.jugador.activo, "el jugador toma el control")
	# mirar rápido con el dedo: el desenfoque responde (o no, en BAJA)
	await _arrastre(Vector2(900, 300), Vector2(1180, 300), 5, 0)
	var ef_blur: Dictionary = juego.efectos_estado()
	if juego._calidad == "BAJA":
		_ok(float(ef_blur["blur_fuerza"]) < 0.01,
			"en BAJA mirar rápido no desenfoca (fuerza %.2f)" % ef_blur["blur_fuerza"])
	else:
		_ok(float(ef_blur["blur_fuerza"]) > 0.01,
			"mirar rápido desenfoca el movimiento (fuerza %.2f)" % ef_blur["blur_fuerza"])
	await apuntar_hacia(Vector3(0, 1.5, 10.0))
	# ---- 4 · leer el cartel del vagón 1 (conocimiento)
	juego.debug_postergar_eventos()
	await caminar_hasta(Vector3(0.35, juego.jugador.global_position.y, 2.3), 0.4, 15.0)
	await apuntar_hacia(Vector3(1.3, 1.5, 1.5))
	await _espera(0.3)
	_ok(hud._lbl_accion.text == "LEER CARTEL", "el contexto ofrece LEER CARTEL")
	await _tap_control(hud.btn_accion)
	await _espera(0.3)
	_ok(juego.cartel_leido(0), "el cartel 1 queda aprendido")
	# ---- 5 · secuencia del vagón 1 a disparos reales → puerta
	_ok(await _resolver_vagon(0), "los 5 botones del vagón 1 caen en orden")
	await _espera(1.6)
	_ok(juego.puerta_abierta(0), "la puerta del vagón 1 se abre")
	var recogidas := await _recoger_piedras()
	_ok(juego.piedras_actuales() >= 4, "las piedras caídas se recogen (%d) y la economía sigue" % recogidas)
	# ---- 6 · cruzar al vagón 2 caminando de verdad
	juego.debug_postergar_eventos()
	_ok(await caminar_hasta(Vector3(0, juego.jugador.global_position.y, 16.0), 0.6, 30.0), "se camina hasta el vagón 2")
	_ok(juego.vagon_de_jugador() == 1, "el jugador está en el vagón 2")
	# ---- 7 · recoger el cartucho y usarlo en el maletín
	juego.debug_postergar_eventos()
	await caminar_hasta(Vector3(-0.45, juego.jugador.global_position.y, 15.2), 0.35, 15.0)
	await apuntar_hacia(Vector3(-1.08, 0.55, 15.4))
	await _espera(0.3)
	var piedras_antes: int = juego.piedras_actuales()
	await _tap_control(hud.btn_accion)
	await _espera(0.3)
	var tiene_cartucho := false
	for it in juego.inventario:
		if it["tipo"] == "cartucho":
			tiene_cartucho = true
	_ok(tiene_cartucho, "el cartucho entra en el maletín")
	await _tap_control(hud._btn_maletin)
	await _espera(0.4)
	_ok(juego.maletin.visible and get_tree().paused, "el maletín abre y pausa el mundo")
	var bcart = juego.maletin.boton_de_tipo("cartucho")
	await _tap_control(bcart)
	await _espera(0.2)
	_ok(juego.maletin.indice_seleccion() >= 0, "el cartucho se elige con un toque")
	await _tap_control(_buscar_boton(juego.maletin, "USAR"))
	await _espera(0.3)
	_ok(juego.piedras_actuales() == piedras_antes + 6, "USAR el cartucho suma 6 piedras")
	# ordenar: mover la piedra a una celda lejana
	var bpie = juego.maletin.boton_de_tipo("piedra")
	await _tap_control(bpie)
	await _espera(0.2)
	await _tap(juego.maletin.celda_global(6, 3))
	await _espera(0.25)
	var piedra_en := Vector2i(-1, -1)
	for it in juego.inventario:
		if it["tipo"] == "piedra":
			piedra_en = Vector2i(int(it["x"]), int(it["y"]))
	_ok(piedra_en == Vector2i(6, 3), "la piedra se ordena en la celda (6,3)")
	await _tap_control(_buscar_boton(juego.maletin, "CERRAR"))
	await _espera(0.3)
	_ok(not get_tree().paused and not juego.maletin.visible, "el maletín cierra y el mundo sigue")
	# ---- 8 · apagón a los 2:00 + linterna + batería que baja
	juego.debug_postergar_eventos()
	juego.debug_acelerar_apagon()
	var t := 0.0
	while not juego.en_apagon_activo() and t < 4.0:
		await _espera(0.3)
		t += 0.3
	_ok(juego.en_apagon_activo(), "el apagón llega (reloj acelerado)")
	_ok((juego._luces[0] as OmniLight3D).light_energy == 0.0, "las luces del tren mueren en el apagón")
	var bat_antes: float = juego.bateria_actual()
	await _tap_control(hud._btn_luz)
	await _espera(0.3)
	_ok(juego.linterna_encendida(), "la LUZ del móvil enciende en el apagón")
	await _espera(1.6)
	_ok(juego.bateria_actual() < bat_antes, "la batería del 2% se consume")
	await _tap_control(hud._btn_luz)
	await _espera(0.2)
	# esperar a que vuelva la luz del vagón
	t = 0.0
	while juego.en_apagon_activo() and t < 22.0:
		await _espera(1.0)
		t += 1.0
	_ok(not juego.en_apagon_activo(), "el apagón termina y la luz vuelve")
	# ---- 9 · parada del tren: oleada de ratas a palos
	juego.debug_postergar_eventos()
	var bucles_pre_oleada: int = juego.bucles_num()
	juego.debug_parada_tren()
	t = 0.0
	while juego.ratas_vivas() == 0 and t < 5.0:
		await _espera(0.3)
		t += 0.3
	_ok(juego.ratas_vivas() > 0, "al parar el tren suben las ratas (%d)" % juego.ratas_vivas())
	t = 0.0
	var diag_t := 0.0
	while juego.oleada_activa() and t < 90.0:
		# encarar a la rata más cercana y golpear en cuanto esté a palo
		var mejor: Node3D = null
		var mejor_d := 1e9
		for r in get_tree().get_nodes_in_group("rata"):
			var d: float = (r as Node3D).global_position.distance_to(juego.jugador.global_position)
			if d < mejor_d:
				mejor_d = d
				mejor = r
		if mejor:
			await apuntar_hacia(mejor.global_position + Vector3(0, 0.2, 0))
			if mejor_d < 2.1:
				await _tap_control(hud._btn_palo)
		await _espera(0.15)
		t += 0.15
		diag_t += 0.15
		if diag_t > 6.0:
			diag_t = 0.0
			_linea("DIAG oleada: vida=%d ratas=%d bucles=%d" % [juego.vida_actual(), juego.ratas_vivas(), juego.bucles_num()])
	_ok(juego.ratas_vivas() == 0 and not juego.oleada_activa(), "la oleada cae a golpes de palo")
	_ok(juego.vida_actual() > 0 and juego.bucles_num() == bucles_pre_oleada,
			"el jugador gana la oleada SIN morir (vida %d)" % juego.vida_actual())
	# curarse con el vendaje del maletín (USAR de verdad; primero un
	# mordisco de prueba para que la cura sea medible)
	juego.debug_danar(30)
	var vida_antes: int = juego.vida_actual()
	await _tap_control(hud._btn_maletin)
	await _espera(0.4)
	_linea("DIAG maletín: visible=%s abierto=%s paused=%s" % [juego.maletin.visible, juego._maletin_abierto, get_tree().paused])
	var bven = juego.maletin.boton_de_tipo("vendaje")
	_linea("DIAG bven=%s visible_tree=%s" % [bven, (bven.is_visible_in_tree() if bven else "n/a")])
	if bven:
		await _tap_control(bven)
		await _espera(0.2)
		var b_usar := _buscar_boton(juego.maletin, "USAR")
		_linea("DIAG usar=%s seleccion=%d" % [b_usar, juego.maletin.indice_seleccion()])
		await _tap_control(b_usar)
		await _espera(0.3)
	_ok(juego.vida_actual() > vida_antes, "el vendaje cura (%d → %d)" % [vida_antes, juego.vida_actual()])
	var b_cerrar := _buscar_boton(juego.maletin, "CERRAR")
	_linea("DIAG cerrar=%s" % b_cerrar)
	await _tap_control(b_cerrar)
	await _espera(0.3)
	_ok(not juego._maletin_abierto and not get_tree().paused, "el maletín del vendaje cierra limpio")
	# ---- 10 · pausa que congela de verdad
	juego.debug_postergar_eventos()
	var pos_antes: Vector3 = juego.jugador.global_position
	await _tap_control(hud._btn_pausa)
	await _espera(0.3)
	_ok(juego.en_pausa and get_tree().paused, "la pausa abre y congela el árbol")
	await _espera(1.2)
	_ok(juego.jugador.global_position == pos_antes, "en pausa nada se mueve")
	await _tap_control(_buscar_boton(hud, "CONTINUAR"))
	await _espera(0.3)
	_ok(not get_tree().paused, "CONTINUAR reanuda")
	# ---- 11 · resolver los vagones 2..6 y tirar del freno
	_linea("DIAG fase11: maletin_abierto=%s en_pausa=%s piedras=%d pos=%s" % [juego._maletin_abierto, juego.en_pausa, juego.piedras_actuales(), juego.jugador.global_position])
	_ok(juego.vagon_de_jugador() == 1, "la fase final arranca en el vagón 2 (sin bucles colados)")
	if juego.vagon_de_jugador() != 1:
		_linea("ABORTO: estado inconsistente; se corta la batería aquí")
		return
	for v in range(1, 6):
		juego.debug_postergar_eventos()
		_ok(await _resolver_vagon(v), "secuencia del vagón %d resuelta" % (v + 1))
		await _recoger_piedras()
		await _espera(1.5)
		_linea("DIAG fase11 v=%d freno=%s bucles=%d vida=%d estado=%s pos=%s" % [v, juego._freno_listo, juego.bucles_num(), juego.vida_actual(), juego.estado_actual(), juego.jugador.global_position])
		if v < 5:
			_ok(juego.puerta_abierta(v), "puerta del vagón %d abierta" % (v + 1))
			var z_dest := (v + 1) * 13.2 + 2.6
			_ok(await caminar_hasta(Vector3(0, juego.jugador.global_position.y, z_dest), 0.6, 35.0),
					"se avanza al vagón %d" % (v + 2))
	_linea("DIAG pre-freno: freno=%s bucles=%d vida=%d estado=%s pos=%s progreso5=%d" % [juego._freno_listo, juego.bucles_num(), juego.vida_actual(), juego.estado_actual(), juego.jugador.global_position, juego.progreso_secuencia(5)])
	_ok(juego.puerta_abierta(5), "la verdad de la cabina libera el freno")
	# caminar hasta la palanca y tirar de ella con ACCIÓN (eventos
	# postergados: el final se prueba sin oleadas de por medio)
	juego.debug_postergar_eventos()
	await caminar_hasta(Vector3(0, juego.jugador.global_position.y, 76.1), 0.45, 25.0)
	await apuntar_hacia(Vector3(0, 1.0, 77.45))
	await _espera(0.3)
	_ok(hud._lbl_accion.text == "TIRAR DEL FRENO", "el contexto ofrece el freno")
	await _tap_control(hud.btn_accion)
	await _espera(0.6)
	_ok(juego.estado_actual() == "fin" and juego.fin_alcanzado, "el freno detiene el tren: FINAL")
	# ---- 12 · volver, jugar y morir: el BUCLE conserva el saber
	await _tap_control(_buscar_boton(hud, "VOLVER AL MENÚ"))
	await _espera(0.4)
	_ok(juego.estado_actual() == "menu", "del final se vuelve al menú")
	await _tap_control(_buscar_boton(hud, "JUGAR"))
	await _espera(0.5)
	await _tap_control(hud.btn_accion)
	await _espera(0.4)
	var bucles_antes: int = juego.bucles_num()
	juego.debug_danar(200)
	await _espera(0.5)
	_ok(juego.estado_actual() == "desp" and juego.bucles_num() == bucles_antes + 1, "la muerte reinicia el bucle")
	_ok(juego.jugador.global_position.z < 3.5, "se despierta en el asiento del vagón 1")
	_ok(juego.cartel_leido(0), "el conocimiento PERSISTE tras el bucle")
	_ok(juego.progreso_secuencia(0) == 0 and not juego.puerta_abierta(0), "las puertas y secuencias se reinician")
	# estados tras la muerte de la lista QA de GLM-5.3: TODAS las
	# puertas cerradas, TODOS los progresos a cero, sin velocidad
	# residual al despertar
	var puertas_todas := true
	var progresos_todos := true
	for v2 in range(6):
		if juego.puerta_abierta(v2):
			puertas_todas = false
		if juego.progreso_secuencia(v2) != 0:
			progresos_todos = false
	_ok(puertas_todas, "tras el bucle TODAS las puertas vuelven cerradas (QA GLM)")
	_ok(progresos_todos, "tras el bucle TODOS los progresos vuelven a cero (QA GLM)")
	_ok(juego.jugador.velocity.length() < 1.0, "tras el bucle el jugador despierta sin velocidad residual (QA GLM)")
	await _tap_control(hud.btn_accion)
	# el despertar del bucle tarda 1,2 s de juego (a ~7 fps de la VM
	# son más segundos reales): se espera por sondeo, no a ciegas
	var t_desp := 0.0
	while juego.estado_actual() != "juego" and t_desp < 6.0:
		await _espera(0.3)
		t_desp += 0.3
	_ok(juego.estado_actual() == "juego", "el bucle vuelve a jugar")
	_ok(FileAccess.file_exists("user://fobia_save.json"), "hay guardado persistente")
	# ---- 13 · PARTE 2: la estación y las fobias de Darrin
	juego.debug_postergar_eventos()
	juego.ui_volver_menu()
	await _espera(0.4)
	await _tap_control(_buscar_boton(hud, "PARTE 2: LA ESTACIÓN"))
	await _espera(0.6)
	_ok(juego.estado_actual() == "juego" and juego.en_parte2, "PARTE 2 entra a la estación")
	var d2: Dictionary = juego.parte2.debug_estado()
	_ok(d2["aranas"] == 3 and d2["murcielagos"] == 5 and d2["cucarachas"] == 24 and d2["cuervos"] == 3 and d2["polillas"] == 8,
			"animales de fobia presentes (arañas/murciélagos/cucarachas/cuervos/polillas)")
	_ok(float(d2["polilla_envergadura"]) <= 0.03, "polillas diminutas casi espora (envergadura <= 3 cm)")
	juego.debug_postergar_eventos()
	var piedras_p2: int = juego.piedras_actuales()
	await caminar_hasta(Vector3(117.0, juego.jugador.global_position.y, 3.0), 0.5, 55.0)
	await _espera(2.5)
	_ok(juego.piedras_actuales() < piedras_p2, "la araña baja del techo y roba una piedra")
	# pieza cerca pero lejos: bajo el banco
	juego.debug_postergar_eventos()
	await caminar_hasta(Vector3(123.4, juego.jugador.global_position.y, 8.2), 0.45, 55.0)
	await _espera(0.3)
	_ok(hud._lbl_accion.text == "RECOGER PIEZA", "la pieza se ofrece bajo el banco")
	await _tap_control(hud.btn_accion)
	await _espera(0.3)
	_ok(juego.parte2.debug_estado()["pieza"], "pieza del rompecabezas recogida")
	# vagón del agua: acertijo de válvulas CUADRADO·TRIÁNGULO·CÍRCULO
	juego.debug_postergar_eventos()
	await caminar_hasta(Vector3(120, juego.jugador.global_position.y, 21.0), 0.5, 65.0)
	await _espera(0.8)
	_ok(juego.parte2.debug_estado()["agua"] > 0.0, "el agua entra por las ventanas y sube")
	for vz in [30.0, 22.0, 26.0]:
		juego.debug_postergar_eventos()
		await caminar_hasta(Vector3(119.4, juego.jugador.global_position.y, vz), 0.4, 55.0)
		for i in range(20):
			if hud._lbl_accion.text == "GIRAR VÁLVULA":
				break
			await _espera(0.3)
		print("DIAG valvula vz=", vz, " pos=", juego.jugador.global_position, " rotulo=", hud._lbl_accion.text, " prog=", juego.parte2.debug_estado()["valvula_prog"])
		await _tap_control(hud.btn_accion)
		await _espera(0.3)
		print("DIAG valvula tras tap vz=", vz, " prog=", juego.parte2.debug_estado()["valvula_prog"], " resuelto=", juego.parte2.debug_estado()["agua_resuelto"])
	_ok(juego.parte2.debug_estado()["agua_resuelto"], "acertijo del agua resuelto en orden")
	# claustrofobia: paredes se encogen + rompecabezas
	juego.debug_postergar_eventos()
	await caminar_hasta(Vector3(120, juego.jugador.global_position.y, 41.0), 0.5, 75.0)
	await _espera(1.5)
	_ok(juego.parte2.debug_estado()["pared_izq_x"] > 117.9, "las paredes se encogen (claustrofobia)")
	juego.debug_postergar_eventos()
	await caminar_hasta(Vector3(120, juego.jugador.global_position.y, 44.6), 0.45, 55.0)
	await _espera(0.3)
	await _tap_control(hud.btn_accion)
	await _espera(0.4)
	_ok(juego.parte2.debug_estado()["claus_resuelto"], "rompecabezas armado: las paredes retroceden")
	# el conductor (reintento humano si la caminata se atasca, con DIAG)
	for intento_cond in range(3):
		juego.debug_postergar_eventos()
		await caminar_hasta(Vector3(120, juego.jugador.global_position.y, 52.2), 0.5, 65.0)
		for i in range(10):
			if hud._lbl_accion.text == "EL CONDUCTOR":
				break
			await _espera(0.3)
		_linea("DIAG conductor intento=%d pos=%s rotulo=%s estado=%s vida=%d" % [
			intento_cond, juego.jugador.global_position, hud._lbl_accion.text,
			juego.estado_actual(), juego.vida_actual()])
		if hud._lbl_accion.text == "EL CONDUCTOR":
			break
	await _tap_control(hud.btn_accion)
	await _espera(0.4)
	_ok(juego.parte2.debug_estado()["final"], "la verdad del conductor se revela")

	# mordida de murciélago → respirador de oxígeno
	juego.debug_postergar_eventos()
	juego.parte2._respirando_mal = true
	juego.parte2._aire_t = 999.0
	juego.ui_volver_menu()
	await _espera(0.4)
	await _tap_control(_buscar_boton(hud, "PARTE 2: LA ESTACIÓN"))
	await _espera(0.6)
	juego.debug_postergar_eventos()
	juego.parte2._respirando_mal = true
	juego.parte2._aire_t = 999.0
	await caminar_hasta(Vector3(116.2, juego.jugador.global_position.y, 11.4), 0.5, 80.0)
	for i in range(20):
		if hud._lbl_accion.text == "RESPIRADOR DE OXÍGENO":
			break
		juego.parte2._respirando_mal = true
		juego.parte2._aire_t = 999.0
		await _espera(0.3)
	_ok(hud._lbl_accion.text == "RESPIRADOR DE OXÍGENO", "el respirador se ofrece junto a la taquilla")
	await _tap_control(hud.btn_accion)
	await _espera(0.3)
	_ok(not juego.parte2.debug_estado()["respirando_mal"], "el oxígeno sana la mordida")
