extends Node
## DESCARTE GLM-5.4 (consulta vía Z.ai, 2026-12-09): volcado de UN frame
## en el punto del atasco + pruebas en caliente de sus hipótesis.
## Se corre SIN el deslizamiento asistido (asistido_activo=false).

var juego: Node
var archivo: FileAccess
const PIN := Vector3(0.85, 0, 10.30)

func _reg(s: String) -> void:
	print(s)
	if archivo:
		archivo.store_line(s)
		archivo.flush()

func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ready() -> void:
	archivo = FileAccess.open("/tmp/fobia-glm.txt", FileAccess.WRITE)
	await _espera(0.5)
	var escena: PackedScene = load("res://escenas/juego.tscn")
	juego = escena.instantiate()
	add_child(juego)
	await _espera(1.0)
	juego.saltar_intro()
	await _espera(0.3)
	juego.ui_jugar()
	await _espera(0.3)
	juego.saltar_intro()
	await _espera(0.3)
	var jug = juego.jugador
	jug.asistido_activo = false
	jug.activo = true
	jug.sentado = false
	await _volcado()
	await _pruebas_caliente()
	_reg("GLM_FIN")
	get_tree().quit(0)

func _volcado() -> void:
	var jug = juego.jugador
	var palanca = juego.hud.palanca
	jug.global_position = PIN
	jug.rotation.y = 0.0
	jug.pitch = 0.0
	jug.cabeza.rotation.x = 0.0
	await _espera(0.35)  # asentar (cae al suelo y queda en contacto)
	# --- 1 · velocity ANTES de move_and_slide (un frame manual) ---
	palanca._objetivo = Vector2(0.12, -1)
	await get_tree().physics_frame
	_reg("== VOLCADO GLM en %s ==" % jug.global_position)
	_reg("velocity_tras_proceso=%s real=%s" % [jug.velocity, jug.get_real_velocity()])
	_reg("on_floor=%s on_wall=%s on_ceiling=%s floor_normal=%s wall_normal=%s slides=%d" % [
		jug.is_on_floor(), jug.is_on_wall(), jug.is_on_ceiling(),
		jug.get_floor_normal(), jug.get_wall_normal(), jug.get_slide_collision_count()])
	for i in range(jug.get_slide_collision_count()):
		var c := jug.get_slide_collision(i)
		_reg("  slide[%d] n=%s pos=%s travel=%s remainder=%s prof=%.3f collider=%s" % [
			i, c.get_normal(), c.get_position(), c.get_travel(), c.get_remainder(),
			c.get_depth(), c.get_collider()])
	palanca._objetivo = Vector2.ZERO
	# --- 2 · intersect_shape con la forma EXACTA, margen 0, máscara total ---
	var forma: Shape3D = (jug.get_node("Col") as CollisionShape3D).shape
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.transform = jug.global_transform
	q.margin = 0.0
	q.collision_mask = 0xFFFFFFFF
	q.collide_with_bodies = true
	q.collide_with_areas = true
	var espacio := jug.get_world_3d().direct_space_state
	var solapes: Array = espacio.intersect_shape(q, 64)
	_reg("intersect_shape: %d solapes" % solapes.size())
	for s in solapes:
		_reg("  solape: %s" % s.get("collider"))
	# --- 3 · get_rest_info ---
	var resto: Dictionary = espacio.get_rest_info(q)
	_reg("get_rest_info: %s" % (resto if resto.is_empty() else "punto=%s normal=%s collider=%s" % [resto.get("point"), resto.get("normal"), resto.get("collider")]))
	# --- 4 · body_test_motion con recovery SÍ y NO ---
	var motion := Vector3(0.37, 0, -3.08) * (1.0 / 60.0)
	for recovery in [true, false]:
		var res := PhysicsTestMotionResult3D.new()
		var golpe: bool = jug.test_motion(jug.global_transform, motion, 0.001, res, 8, recovery)
		if golpe:
			_reg("test_motion recovery=%s: GOLPE travel=%s remainder=%s colisiones=%d punto=%s normal=%s prof=%.3f" % [
				recovery, res.get_travel(), res.get_remainder(), res.get_collision_count(),
				res.get_collision_point(), res.get_collision_normal(), res.get_collision_depth()])
		else:
			_reg("test_motion recovery=%s: LIBRE (travel completo)" % recovery)

func _caso(nombre: String) -> void:
	var jug = juego.jugador
	var palanca = juego.hud.palanca
	jug.global_position = PIN
	jug.rotation.y = 0.0
	jug.pitch = 0.0
	jug.cabeza.rotation.x = 0.0
	await _espera(0.3)
	var antes: Vector3 = jug.global_position
	palanca._objetivo = Vector2(0.12, -1)
	await _espera(2.0)
	palanca._objetivo = Vector2.ZERO
	_reg("CALIENTE %-28s desplazamiento=%.3f" % [nombre, jug.global_position.distance_to(antes)])

func _pruebas_caliente() -> void:
	var jug = juego.jugador
	await _caso("base (margen .02, slides 4)")
	jug.safe_margin = 0.001
	await _caso("safe_margin=0.001")
	jug.safe_margin = 0.02
	jug.max_slides = 8
	await _caso("max_slides=8")
	jug.max_slides = 4
	jug.wall_min_slide_angle = 0.0
	await _caso("wall_min_slide_angle=0")
	jug.safe_margin = 0.001
	jug.max_slides = 8
	await _caso("las tres juntas")
	jug.safe_margin = 0.02
	jug.max_slides = 4
	jug.wall_min_slide_angle = deg_to_rad(15.0)
