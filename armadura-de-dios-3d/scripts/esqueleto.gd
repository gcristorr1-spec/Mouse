extends CharacterBody3D

## Esqueleto enemigo: patrulla entre dos puntos, persigue al caballero si se
## acerca y lo golpea cuerpo a cuerpo (la guardia con la espada lo bloquea).

const GRAVEDAD := 22.0

var vida := 3
var radio := 0.5
var velocidad := 1.3
var punto_a := Vector3.ZERO
var punto_b := Vector3.ZERO

var _hacia_b := true
var _enfriamiento := 0.0
var _viento := -1.0  # preparación del golpe
var _visual: Node3D
var _brazo: Node3D
var _herido_t := 0.0
var _muriendo := 0.0

func _ready() -> void:
	add_to_group("enemigos")
	_construir()

func colocar(a: Vector3, b: Vector3) -> void:
	punto_a = a
	punto_b = b
	global_position = a

func _construir() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.4
	col.shape = cap
	col.position = Vector3(0, 0.75, 0)
	add_child(col)
	_visual = Node3D.new()
	add_child(_visual)
	var hueso := Util.material("hueso")
	_visual.add_child(Util.caja(Vector3(0.2, 0.5, 0.22), hueso, Vector3(-0.11, 0.25, 0)))
	_visual.add_child(Util.caja(Vector3(0.2, 0.5, 0.22), hueso, Vector3(0.11, 0.25, 0)))
	_visual.add_child(Util.caja(Vector3(0.52, 0.6, 0.26), hueso, Vector3(0, 0.85, 0)))
	_visual.add_child(Util.caja(Vector3(0.36, 0.36, 0.36), hueso, Vector3(0, 1.42, 0)))
	var ojo := Util.material_color(Color(0.9, 0.1, 0.1), Color(0.9, 0.1, 0.1, 1))
	_visual.add_child(Util.caja(Vector3(0.06, 0.06, 0.02), ojo, Vector3(-0.08, 1.44, 0.19)))
	_visual.add_child(Util.caja(Vector3(0.06, 0.06, 0.02), ojo, Vector3(0.08, 1.44, 0.19)))
	_brazo = Node3D.new()
	_brazo.position = Vector3(0.36, 1.1, 0)
	_visual.add_child(_brazo)
	_brazo.add_child(Util.caja(Vector3(0.14, 0.55, 0.16), hueso, Vector3(0, -0.24, 0)))
	_visual.add_child(Util.caja(Vector3(0.14, 0.55, 0.16), hueso, Vector3(-0.36, 0.86, 0)))

func _physics_process(delta: float) -> void:
	if vida <= 0:
		_muriendo += delta
		_visual.rotation.x = lerpf(_visual.rotation.x, -PI / 2.0, 0.12)
		_visual.position.y = -_muriendo * 0.35
		if _muriendo > 1.1:
			queue_free()
		return
	_enfriamiento = maxf(0.0, _enfriamiento - delta)
	if _herido_t > 0.0:
		_herido_t -= delta
		_visual.position.x = sin(_herido_t * 60.0) * 0.03

	var jugador = get_tree().get_first_node_in_group("jugador")
	var destino := punto_b if _hacia_b else punto_a
	var vel := velocidad
	if jugador:
		var dj: Vector3 = jugador.global_position - global_position
		dj.y = 0
		if dj.length() < 5.0:
			destino = jugador.global_position
			vel = 2.3
			if dj.length() < 1.45 and _enfriamiento <= 0.0 and _viento < 0.0:
				_viento = 0.0
		elif (destino - global_position).length() < 0.4:
			_hacia_b = not _hacia_b

	var dir: Vector3 = destino - global_position
	dir.y = 0
	if _viento >= 0.0:
		# preparando el golpe: quieto, brazo en alto
		_viento += delta
		_brazo.rotation.x = lerpf(_brazo.rotation.x, -2.2, 0.3)
		dir = Vector3.ZERO
		if _viento >= 0.38:
			_viento = -1.0
			_enfriamiento = 1.25
			_brazo.rotation.x = 0.6
			if jugador:
				var d2: Vector3 = jugador.global_position - global_position
				d2.y = 0
				if d2.length() < 2.0:
					jugador.golpe_cuerpo(global_position)
	else:
		_brazo.rotation.x = lerpf(_brazo.rotation.x, 0.1, 0.15)

	if dir.length() > 0.05:
		dir = dir.normalized()
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(dir.x, dir.z), 0.2)
	velocity.x = dir.x * vel
	velocity.z = dir.z * vel
	if not is_on_floor():
		velocity.y -= GRAVEDAD * delta
	else:
		velocity.y = -0.5
	move_and_slide()

func recibir_dano(cantidad: int, _origen: Vector3) -> void:
	if vida <= 0:
		return
	vida -= cantidad
	_herido_t = 0.25
