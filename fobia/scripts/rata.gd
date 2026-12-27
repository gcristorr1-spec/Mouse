extends CharacterBody3D
## La rata de FOBIA: cuerpo de primitivas con OJOS ROJOS encendidos,
## corre hacia el jugador, muerde con enfriamiento y muere a palos
## (2 golpes; 1 si la piedra lleva Horquilla de acero). Chilla al nacer
## y al morir. Colisiona con todo: nada de atravesar asientos ni paredes.

var objetivo: Node3D
var juego: Node
var velocidad := 2.05
var vida := 2
var _enfriamiento := 0.0
var _chillido_t := 0.0
var _cola: MeshInstance3D
var _t := 0.0

func _ready() -> void:
	add_to_group("rata")
	collision_layer = 4
	collision_mask = 1 | 2
	safe_margin = 0.02
	var col := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.16
	capsula.height = 0.55
	col.shape = capsula
	col.rotation_degrees.z = 90.0  # tumbada: el cuerpo va horizontal
	col.position.y = 0.17
	add_child(col)
	var piel := StandardMaterial3D.new()
	piel.albedo_texture = load("res://textures/piel_rata.png") as Texture2D
	piel.roughness = 1.0
	# cuerpo
	var cuerpo := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16; sm.height = 0.32; sm.radial_segments = 10; sm.rings = 6
	cuerpo.mesh = sm
	cuerpo.scale = Vector3(1.0, 0.82, 1.7)
	cuerpo.position.y = 0.17
	cuerpo.material_override = piel
	add_child(cuerpo)
	# cabeza
	var cabeza := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.10; hm.height = 0.20; hm.radial_segments = 8; hm.rings = 5
	cabeza.mesh = hm
	cabeza.scale = Vector3(0.8, 0.75, 1.3)
	cabeza.position = Vector3(0, 0.16, -0.30)
	cabeza.material_override = piel
	add_child(cabeza)
	# OJOS ROJOS encendidos
	var ojo_mat := StandardMaterial3D.new()
	ojo_mat.albedo_color = Color(1, 0.05, 0.03)
	ojo_mat.emission_enabled = true
	ojo_mat.emission = Color(1, 0.04, 0.02)
	ojo_mat.emission_energy_multiplier = 3.2
	for lado in [-1.0, 1.0]:
		var ojo := MeshInstance3D.new()
		var om := SphereMesh.new()
		om.radius = 0.021; om.height = 0.042; om.radial_segments = 6; om.rings = 4
		ojo.mesh = om
		ojo.position = Vector3(0.05 * lado, 0.20, -0.40)
		ojo.material_override = ojo_mat
		add_child(ojo)
	# cola
	_cola = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.008; cm.bottom_radius = 0.02; cm.height = 0.42
	_cola.mesh = cm
	_cola.rotation_degrees.x = 78.0
	_cola.position = Vector3(0, 0.13, 0.36)
	var cola_mat := StandardMaterial3D.new()
	cola_mat.albedo_color = Color(0.45, 0.32, 0.30)
	_cola.material_override = cola_mat
	add_child(_cola)

func _physics_process(delta: float) -> void:
	_t += delta
	_enfriamiento = maxf(0.0, _enfriamiento - delta)
	_chillido_t -= delta
	if _chillido_t <= 0.0:
		_chillido_t = randf_range(2.5, 5.0)
		if juego and juego.has_method("sonar_chillido"):
			juego.sonar_chillido(global_position)
	if objetivo == null or not is_instance_valid(objetivo):
		velocity = Vector3.ZERO
		return
	var destino := objetivo.global_position
	var hacia := destino - global_position
	hacia.y = 0.0
	var dist := hacia.length()
	if dist > 0.85:
		var dir := hacia / dist
		velocity.x = dir.x * velocidad
		velocity.z = dir.z * velocidad
		look_at(global_position + dir, Vector3.UP)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		if _enfriamiento <= 0.0:
			_enfriamiento = 1.1
			if juego and juego.has_method("jugador_danado"):
				juego.jugador_danado(4, global_position)
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = -0.5
	move_and_slide()
	_cola.rotation_degrees.x = 78.0 + sin(_t * 9.0) * 9.0

func recibir_golpe(dano: int, _desde: Vector3) -> void:
	vida -= dano
	if juego and juego.has_method("sonar_chillido"):
		juego.sonar_chillido(global_position)
	if vida <= 0:
		if juego and juego.has_method("rata_muerta"):
			juego.rata_muerta(self)
		queue_free()
