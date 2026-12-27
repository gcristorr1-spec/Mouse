extends RigidBody3D
## La piedra de la resortera: cuerpo FÍSICO con CCD. Al chocar con un
## botón (Area3D en grupo «boton») lo presiona; al quedar quieta en el
## suelo se vuelve recogible con ACCIÓN (grupo «piedra_suelo»).

var recogible := false
var _quieta_t := 0.0
var danina := true  # con Horquilla de acero, derriba ratas de un golpe

func _ready() -> void:
	add_to_group("piedra")
	collision_layer = 8
	collision_mask = 1 | 4 | 16
	continuous_cd = true  # en Godot 4.7 es un bool (CCD por rayo)
	contact_monitor = true
	max_contacts_reported = 4
	var forma := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = 0.045
	forma.shape = esfera
	add_child(forma)
	var malla := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.045
	sm.height = 0.09
	sm.radial_segments = 10
	sm.rings = 6
	malla.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.40, 0.38)
	mat.roughness = 0.95
	malla.material_override = mat
	add_child(malla)
	body_entered.connect(_al_chocar)

func _al_chocar(cuerpo: Node) -> void:
	if cuerpo.is_in_group("rata"):
		cuerpo.recibir_golpe(2 if danina else 1, global_position)

func _physics_process(delta: float) -> void:
	if recogible:
		return
	# quieta = recogible, caiga donde caiga (suelo, asiento o rincón):
	# la economía de piedras no puede perder ni una por el camino
	if linear_velocity.length() < 0.35:
		_quieta_t += delta
		if _quieta_t > 0.5:
			recogible = true
			add_to_group("piedra_suelo")
	else:
		_quieta_t = 0.0
