extends Node
## DIAGNÓSTICO DE DISPARO (temporal): reproduce el flujo EXACTO de la
## batería para la secuencia del vagón 1 registrando (a) TODA entrada
## de cuerpo en TODA área de botón (vagón, índice, velocidad y posición
## de la piedra), (b) la trayectoria de cada piedra por frame físico
## con su distancia mínima a cada botón del vagón 1, (c) el error de
## puntería real (yaw/pitch del jugador vs el calculado) al disparar y
## (d) el progreso frame a frame durante la ventana del disparo.
## Objetivo: nombrar QUÉ área registra el golpe que resetea la
## secuencia en el disparo al botón 4 (medido en la batería sola del
## 2026-12-09: progreso 4 → 0 desde (-0.0068, 0, 10.0183)).

var juego: Node
var archivo: FileAccess
var _piedra_actual: RigidBody3D = null
var _piedras_vistas := {}
var _min_dist := {}
var _t_disparo := -1.0
var _progreso_prev := -1

func _reg(s: String) -> void:
	print(s)
	if archivo:
		archivo.store_line(s)
		archivo.flush()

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
		_reg("AVISO: tap en control nulo")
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
	# ERROR DE PUNTERÍA REAL tras aplicar los arrastres
	var ojos2: Vector3 = jug.posicion_ojos()
	var dir2 := punto - ojos2
	var yaw_real_obj := atan2(-dir2.x, -dir2.z)
	var err_yaw: float = wrapf(yaw_real_obj - jug.rotation.y, -PI, PI)
	var pitch_obj2 := atan2(dir2.y, Vector2(dir2.x, dir2.z).length())
	_reg("    APUNTAR: err_yaw=%.4f rad (%.2f°) err_pitch=%.4f pos=%s vel=%s valor=%s" % [
		err_yaw, rad_to_deg(err_yaw), pitch_obj2 - jug.pitch, jug.global_position,
		jug.velocity, juego.hud.palanca.valor])

func caminar_hasta(dest: Vector3, tol := 0.5, tope := 45.0) -> bool:
	var palanca = juego.hud.palanca
	var pc: Vector2 = palanca.get_global_rect().get_center()
	var t := 0.0
	var presionado := false
	var sin_avance := 0.0
	var pos_ref: Vector3 = juego.jugador.global_position
	while t < tope:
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
		var desf := valor * 82.0
		if not presionado:
			_toque(pc, true, 1)
			await _espera(0.05)
			presionado = true
		var dgr := InputEventScreenDrag.new()
		dgr.position = pc + desf
		dgr.relative = desf
		dgr.index = 1
		Input.parse_input_event(dgr)
		await _espera(0.3)
		t += 0.3
		sin_avance += 0.3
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

func _recoger_piedras() -> int:
	var recogidas := 0
	var fallidas: Array = []
	for intento in range(20):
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
			fallidas.append(mejor.get_instance_id())
	return recogidas

func _al_entrar_area(cuerpo: Node, area: Area3D) -> void:
	if cuerpo is RigidBody3D:
		_reg("    AREA>>> vagón=%s índice=%s cuerpo=%s vel=%.2f pos=%s progreso_antes=%d" % [
			area.get_meta("vagon"), area.get_meta("indice"), cuerpo.name,
			(cuerpo as RigidBody3D).linear_velocity.length(),
			(cuerpo as RigidBody3D).global_position, juego.progreso_secuencia(0)])

func _physics_process(_delta: float) -> void:
	if juego == null:
		return
	var prog: int = juego.progreso_secuencia(0)
	if _progreso_prev >= 0 and prog != _progreso_prev:
		_reg("    PROGRESO %d -> %d (piedra_actual=%s pos=%s)" % [
			_progreso_prev, prog,
			(_piedra_actual.global_position if is_instance_valid(_piedra_actual) else "n/a"),
			juego.jugador.global_position])
	_progreso_prev = prog
	if is_instance_valid(_piedra_actual):
		var pp: Vector3 = _piedra_actual.global_position
		for i in range(5):
			var bp: Vector3 = juego.boton_pos(0, i)
			var d: float = pp.distance_to(bp)
			if d < float(_min_dist.get(i, 1e9)):
				_min_dist[i] = d

func _disparar(v: int, simbolo: int) -> bool:
	var pos: Vector3 = juego.boton_pos(v, simbolo)
	var jug = juego.jugador
	var destino := Vector3(0, jug.global_position.y, pos.z)
	for intento_pos in range(3):
		if jug.global_position.distance_to(destino) <= 0.55:
			break
		await caminar_hasta(destino, 0.35, 20.0)
	_reg("  DISPARO v=%d s=%d desde=%s vel=%s valor=%s piedras=%d progreso=%d" % [
		v, simbolo, jug.global_position, jug.velocity, juego.hud.palanca.valor,
		juego.piedras_actuales(), juego.progreso_secuencia(v)])
	await apuntar_hacia(pos)
	var antes: int = juego.progreso_secuencia(v)
	_min_dist.clear()
	# detectar la piedra nueva tras el toque
	var ids_antes := {}
	for p in get_tree().get_nodes_in_group("piedra"):
		ids_antes[p.get_instance_id()] = true
	await _tap_control(juego.hud._btn_honda)
	for p in get_tree().get_nodes_in_group("piedra"):
		if not ids_antes.has(p.get_instance_id()):
			_piedra_actual = p as RigidBody3D
			_reg("    piedra nueva en %s vel=%s" % [_piedra_actual.global_position, _piedra_actual.linear_velocity])
	var t := 0.0
	while t < 3.0:
		await _espera(0.25)
		t += 0.25
		if juego.progreso_secuencia(v) > antes:
			break
		if juego.progreso_secuencia(v) == 0 and antes == 0 and t > 1.2:
			break
	var mins := ""
	for i in range(5):
		mins += " b%d=%.3f" % [i, float(_min_dist.get(i, -1.0))]
	_reg("  -> progreso=%d (antes=%d) dist_mín_piedra:%s" % [juego.progreso_secuencia(v), antes, mins])
	_piedra_actual = null
	return juego.progreso_secuencia(v) > antes

func _ready() -> void:
	archivo = FileAccess.open("/tmp/fobia-diagshot.txt", FileAccess.WRITE)
	await _espera(0.6)
	var escena: PackedScene = load("res://escenas/juego.tscn")
	juego = escena.instantiate()
	add_child(juego)
	await _espera(1.2)
	# logger en TODAS las áreas de botón de TODOS los vagones
	for v in range(6):
		for i in range(5):
			var area: Area3D = juego._botones[v][i]["area"]
			area.body_entered.connect(_al_entrar_area)
	# prefijo exacto de la batería
	await _tap(Vector2(640, 360))
	await _espera(0.4)
	await _tap_control(_buscar_boton(juego.hud, "OPCIONES"))
	await _espera(0.3)
	for i in range(3):
		await _tap_control(_buscar_boton(juego.hud, "CALIDAD:", true))
		await _espera(0.25)
	await _tap_control(_buscar_boton(juego.hud, "VOLVER"))
	await _espera(0.2)
	await _tap_control(_buscar_boton(juego.hud, "JUGAR"))
	await _espera(0.5)
	await _tap_control(juego.hud.btn_accion)
	await _espera(0.4)
	juego.debug_postergar_eventos()
	await caminar_hasta(Vector3(0.35, juego.jugador.global_position.y, 2.3), 0.4, 15.0)
	await apuntar_hacia(Vector3(1.3, 1.5, 1.5))
	await _espera(0.3)
	await _tap_control(juego.hud.btn_accion)
	await _espera(0.3)
	_reg("cartel_leido=%s" % juego.cartel_leido(0))
	# la secuencia del vagón 1, como la batería (con recogida entre fallos)
	for s in [1, 0, 2, 3, 4]:
		juego.debug_postergar_eventos()
		var logrado := false
		for ciclo in range(4):
			if await _disparar(0, s):
				logrado = true
				break
			await _recoger_piedras()
		_reg("  símbolo %d logrado=%s progreso=%d" % [s, logrado, juego.progreso_secuencia(0)])
		if not logrado:
			break
	_reg("puerta_abierta=%s DIAGSHOT_FIN" % juego.puerta_abierta(0))
	get_tree().quit(0)
