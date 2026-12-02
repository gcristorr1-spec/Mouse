extends Node

## Capturas de la prueba: escenifica 4 momentos y guarda PNG en capturas/.
## (La prueba de mecánicas es el autotest; esto es solo fotografía.)

var mundo: Node3D
var cab: CharacterBody3D

func _ready() -> void:
	mundo = load("res://main.tscn").instantiate()
	add_child(mundo)
	await get_tree().create_timer(0.8).timeout
	cab = get_tree().get_first_node_in_group("jugador")
	await _foto("01_general.png")
	# guardia frente a un esqueleto
	var esq := _esqueleto_cercano()
	if esq:
		_colocar(cab, esq.global_position + Vector3(-1.3, 0.05, 0.4), esq.global_position)
		Input.action_press("guardia")
		await get_tree().create_timer(1.5).timeout
		await _foto("02_guardia.png")
		Input.action_release("guardia")
	# espada en vuelo hacia otro esqueleto
	var esq2 := _esqueleto_cercano()
	if esq2:
		_colocar(cab, esq2.global_position + Vector3(-3.4, 0.05, 0.6), esq2.global_position)
		await get_tree().create_timer(0.3).timeout
		Input.action_press("lanzar")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("lanzar")
		await get_tree().create_timer(0.22).timeout
		await _foto("03_espada_vuelo.png")
		await get_tree().create_timer(2.0).timeout
	# dragón en su arena, con el escudo alzado (sin esqueletos cerca, foto limpia)
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.get("vida_max") == null:
			e.global_position = Vector3(-19, 0.1, -13)
	cab.vida = 3
	_colocar(cab, Vector3(11.8, 0.1, 1.5), Vector3(17.5, 0, 0))
	Input.action_press("escudo")
	var t := 0.0
	while t < 4.5:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if _hay_bola_en_vuelo():
			break
	await _foto("04_dragon.png")
	Input.action_release("escudo")
	print("CAPTURAS_OK")
	get_tree().quit()

func _colocar(nodo: Node3D, pos: Vector3, mirar: Vector3) -> void:
	nodo.global_position = pos
	nodo.velocity = Vector3.ZERO
	var d: Vector3 = mirar - pos
	d.y = 0
	if nodo.get("mirada") != null:
		nodo.mirada = d.normalized()
	var vis = nodo.get_node_or_null("Visual")
	if vis:
		vis.rotation.y = atan2(d.x, d.z)
	# la cámara se reubica de inmediato para encuadrar
	mundo._posicionar_camara(1.0)

func _hay_bola_en_vuelo() -> bool:
	for n in mundo.get_children():
		if n.get_script() != null and str(n.get_script().get_path()).ends_with("bola_fuego.gd"):
			return true
	return false

func _esqueleto_cercano() -> Node3D:
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.get("vida_max") == null and int(e.vida) > 0:
			return e
	return null

func _foto(nombre: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://capturas/" + nombre)
	print("captura: ", nombre, " ", img.get_size())
