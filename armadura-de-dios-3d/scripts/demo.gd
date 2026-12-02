extends Node

## Demo automática para el clip (--write-movie): el bot juega ~18 s mostrando
## movimiento, salto, espadazo, guardia, espada lanzada y el dragón.

var mundo: Node3D
var cab: CharacterBody3D
var dragon: Node3D

func _ready() -> void:
	mundo = load("res://main.tscn").instantiate()
	add_child(mundo)
	await get_tree().create_timer(0.5).timeout
	cab = get_tree().get_first_node_in_group("jugador")
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.get("vida_max") != null:
			dragon = e
	_jugar()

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

func _ir_hacia(destino: Vector3, tol: float = 1.2, timeout: float = 12.0) -> void:
	var t := 0.0
	while t < timeout:
		var d: Vector3 = destino - cab.global_position
		d.y = 0
		if d.length() <= tol:
			break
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
		if ix > 0.35:
			Input.action_press("derecha"); Input.action_release("izquierda")
		elif ix < -0.35:
			Input.action_press("izquierda"); Input.action_release("derecha")
		else:
			Input.action_release("derecha"); Input.action_release("izquierda")
		if iy < -0.35:
			Input.action_press("adelante"); Input.action_release("atras")
		elif iy > 0.35:
			Input.action_press("atras"); Input.action_release("adelante")
		else:
			Input.action_release("adelante"); Input.action_release("atras")
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_soltar_todo()

func _esqueleto() -> Node3D:
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.get("vida_max") == null and int(e.vida) > 0:
			return e
	return null

func _jugar() -> void:
	# paseo con salto
	Input.action_press("derecha")
	await _esperar(0.9)
	await _pulsar("saltar")
	await _esperar(0.9)
	Input.action_release("derecha")
	# pelea cuerpo a cuerpo
	var e1 := _esqueleto()
	if e1:
		await _ir_hacia(e1.global_position, 1.3, 8.0)
		await _pulsar("espada")
		await _esperar(0.5)
		await _pulsar("espada")
		await _esperar(0.4)
		# guardia ante el contraataque
		Input.action_press("guardia")
		await _esperar(1.8)
		Input.action_release("guardia")
		await _pulsar("espada")
		await _esperar(0.5)
	# espada lanzada
	var e2 := _esqueleto()
	if e2:
		await _ir_hacia(e2.global_position, 2.8, 8.0)
		await _pulsar("lanzar")
		await _esperar(1.6)
	# al dragón: escudo contra el fuego y espada lanzada
	if dragon:
		await _ir_hacia(dragon.global_position, 5.2, 12.0)
		Input.action_press("escudo")
		await _esperar(2.6)
		Input.action_release("escudo")
		await _pulsar("lanzar")
		await _esperar(1.8)
	print("DEMO_OK")
	get_tree().quit()
