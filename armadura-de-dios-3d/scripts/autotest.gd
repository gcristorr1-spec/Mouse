extends Node

## AUTOTEST de la prueba 3D: juega por el CAMINO REAL de entrada (acciones
## Input, las mismas del teclado y de los botones táctiles). Sin teletransportes
## para las mecánicas: el bot camina, salta, se defiende y pelea de verdad.

var mundo: Node3D
var cab: CharacterBody3D
var dragon: Node3D
var _t_total := 0.0
var _fallo := ""

func _ready() -> void:
	mundo = load("res://main.tscn").instantiate()
	add_child(mundo)
	await get_tree().create_timer(0.6).timeout
	cab = get_tree().get_first_node_in_group("jugador")
	dragon = null
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.get("vida_max") != null:
			dragon = e
	if cab == null or dragon == null:
		_terminar(false, "no se encontraron caballero o dragón")
		return
	_ejecutar()

func _physics_process(delta: float) -> void:
	_t_total += delta
	if _t_total > 170.0 and _fallo == "":
		_terminar(false, "tiempo agotado (170 s)")

func _terminar(ok: bool, motivo: String) -> void:
	if _fallo != "":
		return
	_fallo = motivo if not ok else "ok"
	if ok:
		print("AUTOTEST_PASS")
	else:
		print("AUTOTEST_FAIL: ", motivo)
	get_tree().quit(0 if ok else 1)

func _esperar(seg: float) -> void:
	await get_tree().create_timer(seg).timeout

func _pulsar(accion: String) -> void:
	Input.action_press(accion)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(accion)

func _soltar_todo() -> void:
	for a in ["izquierda", "derecha", "adelante", "atras", "guardia", "escudo"]:
		Input.action_release(a)

## Camina hacia un punto usando las acciones de movimiento (con la cámara real).
func _ir_hacia(destino: Vector3, tol: float = 1.2, timeout: float = 25.0) -> bool:
	var t := 0.0
	while t < timeout:
		var d: Vector3 = destino - cab.global_position
		d.y = 0
		if d.length() <= tol:
			_soltar_todo()
			return true
		var cam := get_viewport().get_camera_3d()
		var b := cam.global_transform.basis
		var fwd := -b.z
		fwd.y = 0
		fwd = fwd.normalized()
		var rgt := b.x
		rgt.y = 0
		rgt = rgt.normalized()
		var dn := d.normalized()
		var ix: float = dn.dot(rgt)
		var iy: float = -dn.dot(fwd)
		# get_vector(izq, der, adelante, atras): adelante da iy negativo
		if ix > 0.35:
			Input.action_press("derecha")
			Input.action_release("izquierda")
		elif ix < -0.35:
			Input.action_press("izquierda")
			Input.action_release("derecha")
		else:
			Input.action_release("derecha")
			Input.action_release("izquierda")
		if iy < -0.35:
			Input.action_press("adelante")
			Input.action_release("atras")
		elif iy > 0.35:
			Input.action_press("atras")
			Input.action_release("adelante")
		else:
			Input.action_release("adelante")
			Input.action_release("atras")
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_soltar_todo()
	return false

func _esqueleto_vivo_cercano() -> Node3D:
	var mejor: Node3D = null
	var md := 1e9
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.get("vida_max") != null:
			continue
		if int(e.vida) > 0:
			var d: float = (e.global_position - cab.global_position).length()
			if d < md:
				md = d
				mejor = e
	return mejor

func _ejecutar() -> void:
	# 1) MOVIMIENTO por entrada real
	var p0: Vector3 = cab.global_position
	Input.action_press("derecha")
	await _esperar(0.6)
	Input.action_release("derecha")
	var desp: Vector3 = cab.global_position - p0
	desp.y = 0
	if desp.length() < 0.5:
		_terminar(false, "el caballero no se movió con la entrada (desp=%.2f)" % desp.length())
		return
	print("autotest: movimiento ok (%.2f m)" % desp.length())

	# 2) SALTO: sube y vuelve al suelo
	var y0: float = cab.global_position.y
	var y_max := y0
	await _pulsar("saltar")
	var t := 0.0
	while t < 1.4:
		y_max = maxf(y_max, cab.global_position.y)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	if y_max < y0 + 0.45:
		_terminar(false, "el salto no elevó al caballero (max=%.2f)" % y_max)
		return
	if not cab.is_on_floor():
		_terminar(false, "el caballero no volvió al suelo tras el salto")
		return
	print("autotest: salto ok (altura %.2f m)" % (y_max - y0))

	# 3) GUARDIA con la espada contra un esqueleto real
	var esq := _esqueleto_vivo_cercano()
	if esq == null:
		_terminar(false, "no hay esqueleto para la prueba de guardia")
		return
	if not await _ir_hacia(esq.global_position, 1.25, 30.0):
		_terminar(false, "no se pudo llegar al esqueleto")
		return
	cab.ultimo_bloqueo_guardia = false
	var vida_antes: int = cab.vida
	Input.action_press("guardia")
	t = 0.0
	while t < 7.0 and not cab.ultimo_bloqueo_guardia:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	Input.action_release("guardia")
	if not cab.ultimo_bloqueo_guardia:
		_terminar(false, "la guardia no bloqueó ningún golpe del esqueleto")
		return
	if cab.vida != vida_antes:
		_terminar(false, "la guardia dejó pasar daño (vida %d -> %d)" % [vida_antes, cab.vida])
		return
	print("autotest: guardia con espada ok (bloqueos=%d, sin daño)" % cab.bloqueos_guardia)

	# 3b) Se acaba con ese esqueleto a espadazos para despejar el camino
	t = 0.0
	while is_instance_valid(esq) and int(esq.vida) > 0 and t < 12.0:
		await _ir_hacia(esq.global_position, 1.3, 3.0)
		await _pulsar("espada")
		await _esperar(0.35)
		t += 3.35
	print("autotest: esqueleto de la guardia derrotado o en retirada (vida cab=%d)" % cab.vida)

	# 4) ESPADA LANZADA: golpea y VUELVE a la mano
	var esq2 := _esqueleto_vivo_cercano()
	if esq2 == null:
		_terminar(false, "no hay segundo esqueleto para la espada lanzada")
		return
	if not await _ir_hacia(esq2.global_position, 2.6, 30.0):
		_terminar(false, "no se pudo llegar al segundo esqueleto")
		return
	var vida_esq2: int = int(esq2.vida)
	await _pulsar("lanzar")
	if cab.espada_en_mano:
		_terminar(false, "la espada no salió de la mano al lanzar")
		return
	t = 0.0
	while t < 4.5 and not cab.espada_en_mano:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	if not cab.espada_en_mano:
		_terminar(false, "la espada lanzada no volvió a la mano")
		return
	if is_instance_valid(esq2) and int(esq2.vida) >= vida_esq2:
		_terminar(false, "la espada lanzada no dañó al esqueleto")
		return
	print("autotest: espada lanzada ok (daño y regreso verificados)")

	# 5) ESCUDO DE LA FE contra el fuego real del dragón
	if not await _ir_hacia(dragon.global_position, 5.0, 35.0):
		_terminar(false, "no se pudo llegar a la arena del dragón")
		return
	var bloqueos_antes: int = cab.bloqueos_escudo
	var fuego_antes: int = cab.danos_fuego
	Input.action_press("escudo")
	t = 0.0
	while t < 9.0 and cab.bloqueos_escudo <= bloqueos_antes:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	Input.action_release("escudo")
	if cab.bloqueos_escudo <= bloqueos_antes:
		_terminar(false, "el escudo no bloqueó ninguna bola de fuego")
		return
	if cab.danos_fuego != fuego_antes:
		_terminar(false, "el escudo dejó pasar daño de fuego")
		return
	print("autotest: escudo de la fe ok (fuego bloqueado sin daño de fuego)")

	# 6) El DRAGÓN recibe daño (espada lanzada)
	var vida_dragon: int = int(dragon.vida)
	await _pulsar("lanzar")
	t = 0.0
	while t < 4.0 and int(dragon.vida) >= vida_dragon and not cab.espada_en_mano:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	while t < 6.0 and not cab.espada_en_mano:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	if int(dragon.vida) >= vida_dragon:
		_terminar(false, "el dragón no recibió daño de la espada lanzada")
		return
	print("autotest: dragón dañado ok (vida %d -> %d)" % [vida_dragon, int(dragon.vida)])
	_terminar(true, "")
