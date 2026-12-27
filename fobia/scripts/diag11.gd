extends Node
## DIAGNÓSTICO fase 11 (temporal): reproduce _resolver_vagon(1) con
## registro por disparo para nombrar el paso que falla en los vagones ≥2.

var juego: Node
var archivo: FileAccess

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

func caminar_hasta(dest: Vector3, tol := 0.5, tope := 45.0) -> bool:
	var palanca = juego.hud.palanca
	var pc: Vector2 = palanca.get_global_rect().get_center()
	var t := 0.0
	while t < tope:
		var p: Vector3 = juego.jugador.global_position
		var d := dest - p
		d.y = 0.0
		if d.length() < tol:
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
		_toque(pc, true, 1)
		await _espera(0.05)
		var dgr := InputEventScreenDrag.new()
		dgr.position = pc + desf
		dgr.relative = desf
		dgr.index = 1
		Input.parse_input_event(dgr)
		await _espera(0.85)
		_toque(pc + desf, false, 1)
		await _espera(0.1)
		t += 1.1
	return false

func _volcado(tag: String) -> void:
	var jug = juego.jugador
	_reg("[%s] jugador=%s piedras=%d progreso_v1=%d" % [tag, jug.global_position, juego.piedras_actuales(), juego.progreso_secuencia(1)])
	for p in get_tree().get_nodes_in_group("piedra"):
		var rb := p as RigidBody3D
		_reg("   piedra %s vel=%.1f suelo=%s" % [rb.global_position, rb.linear_velocity.length(), rb.is_in_group("piedra_suelo")])

func _disparar_diag(v: int, simbolo: int) -> void:
	var pos: Vector3 = juego.boton_pos(v, simbolo)
	var jug = juego.jugador
	var destino := Vector3(0, jug.global_position.y, pos.z)
	if jug.global_position.distance_to(destino) > 0.6:
		var llego: bool = await caminar_hasta(destino, 0.45, 20.0)
		_reg("  caminar a %s -> %s (jugador en %s)" % [destino, llego, jug.global_position])
	await apuntar_hacia(pos)
	var antes: int = juego.progreso_secuencia(v)
	_reg("  disparo al botón %d pos=%s desde=%s progreso_antes=%d" % [simbolo, pos, jug.global_position, antes])
	await _tap_control(juego.hud._btn_honda)
	await _espera(1.5)
	_reg("  -> progreso=%d (esperado %d)" % [juego.progreso_secuencia(v), antes + 1])
	_volcado("post-disparo")

func _ready() -> void:
	archivo = FileAccess.open("/tmp/fobia-diag11.txt", FileAccess.WRITE)
	await _espera(0.6)
	var escena: PackedScene = load("res://escenas/juego.tscn")
	juego = escena.instantiate()
	add_child(juego)
	await _espera(1.2)
	await _tap(Vector2(640, 360))
	await _espera(0.4)
	await _tap_control(_buscar_boton(juego.hud, "JUGAR"))
	await _espera(0.5)
	await _tap_control(juego.hud.btn_accion)
	await _espera(0.4)
	_reg("estado=%s activo=%s" % [juego.estado_actual(), juego.jugador.activo])
	# teletransporte diagnóstico a la entrada del vagón 2 (el caminar real
	# ya está probado por la batería: checks 13/14)
	juego.jugador.global_position = Vector3(0, 0, 16.0)
	await _espera(0.3)
	_volcado("inicio v2")
	for s in [3, 1, 4, 2, 0]:
		juego.debug_postergar_eventos()
		await _disparar_diag(1, s)
		if juego.progreso_secuencia(1) >= 5:
			break
	_reg("puerta_1_abierta=%s" % juego.puerta_abierta(1))
	_reg("DIAG11_FIN")
	get_tree().quit(0)
