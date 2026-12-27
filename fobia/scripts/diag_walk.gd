extends Node
## DIAGNÓSTICO del caminar por ráfagas (temporal): replica el
## caminar_hasta del autotest con registro por ráfaga para ver por qué
## converge tan lento (destino (0, 9.2) desde (0, 2.3), vagón 1).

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
	if c:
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

func caminar_diag(dest: Vector3, tol := 0.35, tope := 20.0) -> bool:
	var palanca = juego.hud.palanca
	var pc: Vector2 = palanca.get_global_rect().get_center()
	var t := 0.0
	var pos_prev := Vector3(1e9, 0, 0)
	var atascos := 0
	var n := 0
	while t < tope:
		var p: Vector3 = juego.jugador.global_position
		var d := dest - p
		d.y = 0.0
		if d.length() < tol:
			_reg("  ráfaga %d: LLEGÓ pos=%s" % [n, p])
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
		if atascos >= 2:
			desf = Vector2(-82.0 if valor.x >= 0.0 else 82.0, 0)
		_reg("  ráfaga %d: pos=%s dist=%.2f valor=%s atascos=%d palanca_rect=%s" % [n, p, d.length(), valor, atascos, palanca.get_global_rect()])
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
		n += 1
		var pos_ahora: Vector3 = juego.jugador.global_position
		if pos_ahora.distance_to(pos_prev) < 0.05:
			atascos += 1
		else:
			atascos = 0
		pos_prev = pos_ahora
	_reg("  TOPE sin llegar: pos=%s" % juego.jugador.global_position)
	return false

func _ready() -> void:
	archivo = FileAccess.open("/tmp/fobia-walk.txt", FileAccess.WRITE)
	await _espera(0.6)
	var escena: PackedScene = load("res://escenas/juego.tscn")
	juego = escena.instantiate()
	add_child(juego)
	await _espera(1.2)
	await _tap(Vector2(640, 360))
	await _espera(0.4)
	# PREFIJO EXACTO de la batería: OPCIONES + 3 toques de CALIDAD
	await _tap_control(_buscar_boton(juego.hud, "OPCIONES"))
	await _espera(0.3)
	for i in range(3):
		await _tap_control(_buscar_boton_prefijo(juego.hud, "CALIDAD:"))
		await _espera(0.25)
	_reg("calidad tras ciclo: %s escala=%.2f fps=%d" % [juego._calidad, get_viewport().scaling_3d_scale, Engine.get_frames_per_second()])
	await _tap_control(_buscar_boton(juego.hud, "VOLVER"))
	await _espera(0.2)
	await _tap_control(_buscar_boton(juego.hud, "JUGAR"))
	await _espera(0.5)
	await _tap_control(juego.hud.btn_accion)
	await _espera(0.4)
	juego.debug_postergar_eventos()
	_reg("inicio pos=%s fps=%d" % [juego.jugador.global_position, Engine.get_frames_per_second()])
	await caminar_diag(Vector3(0, 0, 9.2), 0.35, 20.0)
	_reg("WALK_FIN pos=%s fps=%d" % [juego.jugador.global_position, Engine.get_frames_per_second()])
	get_tree().quit(0)

func _buscar_boton_prefijo(raiz: Node, texto: String) -> Button:
	for hijo in raiz.get_children():
		if hijo is Button:
			var b := hijo as Button
			if b.is_visible_in_tree() and b.text.begins_with(texto):
				return b
		var r := _buscar_boton_prefijo(hijo, texto)
		if r:
			return r
	return null
