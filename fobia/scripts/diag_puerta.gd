extends Node
## SONDA DE PUERTA (Frente 1, 2026-12-09): la batería sola pasó los
## vagones 1 (checks 1–12) pero el cruce a pie por la puerta abierta
## del vagón 1 NUNCA ocurrió: el jugador quedó en (0,562, 11,649),
## clavado contra la jamba derecha del hueco (x∈[-0,65, 0,65]).
## Esta sonda abre la puerta con la función del juego y ataca el
## cruce desde 4 salidas con la ruta táctil REAL y la misma dirección
## que caminar_hasta, con la traza del asistido encendida, para ver
## qué hace el solver en la jamba: ¿anulación tangencial otra vez?
## ¿el rodeo fija mal? ¿o la dirección del arnés no converge?

var juego: Node
var _f: FileAccess

func _reg(s: String) -> void:
	_f.store_line(s)
	_f.flush()
	print(s)

func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _toque(pos: Vector2, presionado: bool, indice: int) -> void:
	var t := InputEventScreenTouch.new()
	t.position = pos
	t.pressed = presionado
	t.index = indice
	Input.parse_input_event(t)

func _arrastre(desde: Vector2, hasta: Vector2, paso_t: float) -> void:
	var d := InputEventScreenDrag.new()
	d.position = desde
	d.relative = Vector2.ZERO
	d.index = 0
	Input.parse_input_event(d)
	var restante := hasta - desde
	var pasos := 8
	for i in range(pasos):
		var dd := InputEventScreenDrag.new()
		dd.position = desde + restante * float(i + 1) / pasos
		dd.relative = restante / pasos
		dd.index = 0
		Input.parse_input_event(dd)
		await _espera(paso_t / pasos)
	_toque(desde, false, 0)
	await _espera(0.05)

func _centro_zona_mirar() -> Vector2:
	var vp := get_viewport().get_visible_rect().size
	return Vector2(vp.x * 0.75, vp.y * 0.5)

func apuntar_hacia(mundo: Vector3) -> void:
	var jug = juego.jugador
	var ojos: Vector3 = jug.posicion_ojos()
	var dir := mundo - ojos
	var yaw_obj: float = atan2(-dir.x, -dir.z)
	var dyaw: float = wrapf(yaw_obj - jug.rotation.y, -PI, PI)
	var pitch_obj: float = atan2(dir.y, Vector2(dir.x, dir.z).length())
	var dpitch: float = pitch_obj - jug.pitch
	var origen := _centro_zona_mirar()
	if absf(dyaw) > 0.005 or absf(dpitch) > 0.005:
		await _arrastre(origen, origen + Vector2(-dyaw / 0.0032, dpitch / 0.0032), 0.12)

func _caminar(dest: Vector3, tol: float, tope: float, nombre: String) -> bool:
	var palanca = juego.hud.palanca
	var pc: Vector2 = palanca.get_global_rect().get_center()
	var t := 0.0
	var presionado := false
	var sin_avance := 0.0
	var pos_ref: Vector3 = juego.jugador.global_position
	var traza := 0.0
	while t < tope:
		var p: Vector3 = juego.jugador.global_position
		var d := dest - p
		d.y = 0.0
		if d.length() < tol:
			if presionado:
				_toque(pc, false, 1)
			_reg("  %s LLEGÓ en %.1fs pos=%s" % [nombre, t, p])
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
		traza += 0.3
		sin_avance += 0.3
		if traza >= 1.5:
			traza = 0.0
			_reg("  %s t=%.1f pos=%s valor=%s seguir=%s" % [nombre, t, jug.global_position, palanca.valor, jug._seguir_dir])
		if sin_avance >= 1.2:
			sin_avance = 0.0
			if presionado and jug.global_position.distance_to(pos_ref) < 0.1:
				_toque(pc + desf, false, 1)
				presionado = false
				await _espera(0.1)
			pos_ref = jug.global_position
	if presionado:
		_toque(pc, false, 1)
	_reg("  %s NO LLEGÓ pos=%s" % [nombre, juego.jugador.global_position])
	return false

func _buscar_boton(raiz: Node, texto: String) -> Button:
	for hijo in raiz.get_children():
		if hijo is Button:
			var b := hijo as Button
			if b.is_visible_in_tree() and b.text == texto:
				return b
		var r := _buscar_boton(hijo, texto)
		if r:
			return r
	return null

func _tap_control(c: Control) -> void:
	if c == null:
		_reg("AVISO: _tap_control con control nulo")
		return
	var centro: Vector2 = c.get_global_rect().get_center()
	_toque(centro, true, 0)
	await _espera(0.08)
	_toque(centro, false, 0)
	await _espera(0.1)

func _ready() -> void:
	_f = FileAccess.open("/tmp/fobia-diagpuerta.txt", FileAccess.WRITE)
	var escena: PackedScene = load("res://escenas/juego.tscn")
	juego = escena.instantiate()
	add_child(juego)
	await _espera(1.5)
	var hud = juego.hud
	_toque(Vector2(640, 360), true, 0)
	await _espera(0.1)
	_toque(Vector2(640, 360), false, 0)
	await _espera(0.5)
	await _tap_control(_buscar_boton(hud, "JUGAR"))
	await _espera(0.5)
	await _tap_control(hud.btn_accion)
	await _espera(0.4)
	await _tap_control(hud.btn_accion)
	await _espera(0.4)
	_reg("arranque: estado=%s pos=%s" % [juego.estado_actual(), juego.jugador.global_position])
	juego._abrir_puerta(0)
	await _espera(1.6)  # el tween de la puerta dura 1,15 s
	_reg("puerta abierta=%s" % juego.puerta_abierta(0))
	juego.jugador.depurar = true
	var salidas: Array = [
		["A-desde-der", Vector3(1.1, 0.0, 10.2)],
		["B-desde-centro", Vector3(0.0, 0.0, 10.5)],
		["C-desde-izq", Vector3(-1.1, 0.0, 10.2)],
		["D-pegar-jamba", Vector3(0.56, 0.0, 11.0)],
	]
	var cruces := 0
	for s in salidas:
		var jug = juego.jugador
		jug.global_position = s[1]
		jug.velocity = Vector3.ZERO
		jug._seguir_dir = Vector3.ZERO
		jug._seguir_t = 99.0
		await _espera(0.4)
		_reg("SALIDA %s desde %s" % [s[0], jug.global_position])
		if await _caminar(Vector3(-0.45, 0.0, 15.2), 0.35, 14.0, s[0]):
			cruces += 1
		_reg("  -> pos final %s (vagón %d)" % [jug.global_position, juego.vagon_de_jugador()])
	_reg("CRUCES %d/4 %s" % [cruces, "PUERTA_PASS" if cruces == 4 else "PUERTA_FAIL"])
	get_tree().quit()
