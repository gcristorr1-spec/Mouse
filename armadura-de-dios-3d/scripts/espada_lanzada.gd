extends Node3D

## La espada del Espíritu lanzada: sale girando, daña a la ida y a la vuelta,
## y regresa a la mano del caballero (trayectoria bumerán).

const VEL_IDA := 15.0
const VEL_VUELTA := 19.0
const TIEMPO_IDA := 0.55

var direccion := Vector3(0, 0, 1)
var dueno: Node3D = null
var _t := 0.0
var _volviendo := false
var _golpes: Dictionary = {}  # instancia -> tiempo desde el último golpe
var _visual: Node3D

func _ready() -> void:
	_visual = Node3D.new()
	_visual.scale = Vector3.ONE * 1.4
	add_child(_visual)
	var acero := Util.material("acero")
	var oro := Util.material("oro")
	_visual.add_child(Util.caja(Vector3(0.07, 0.85, 0.03), acero, Vector3(0, 0.3, 0)))
	_visual.add_child(Util.caja(Vector3(0.28, 0.05, 0.07), oro, Vector3(0, -0.14, 0)))
	_visual.add_child(Util.caja(Vector3(0.05, 0.22, 0.05), Util.material("madera"), Vector3(0, -0.28, 0)))
	rotation.y = atan2(direccion.x, direccion.z)

func _physics_process(delta: float) -> void:
	_t += delta
	_visual.rotation.y += delta * 22.0
	if not _volviendo:
		position += direccion * VEL_IDA * delta
		if _t >= TIEMPO_IDA:
			_volviendo = true
	else:
		if dueno == null or not is_instance_valid(dueno):
			queue_free()
			return
		var meta: Vector3 = dueno.global_position + Vector3(0, 1.15, 0)
		var d: Vector3 = meta - global_position
		if d.length() < 0.7:
			dueno.recuperar_espada()
			queue_free()
			return
		position += d.normalized() * VEL_VUELTA * delta
	# daño al contacto, a la ida y a la vuelta (con enfriamiento por enemigo)
	for clave in _golpes.keys():
		_golpes[clave] = float(_golpes[clave]) + delta
	for e in get_tree().get_nodes_in_group("enemigos"):
		if not is_instance_valid(e) or e.get("vida") == null or int(e.vida) <= 0:
			continue
		var d: Vector3 = e.global_position + Vector3(0, 0.9, 0) - global_position
		var alcance: float = 0.95 + float(e.get("radio"))
		if d.length() <= alcance:
			var id := e.get_instance_id()
			if not _golpes.has(id) or float(_golpes[id]) > 0.4:
				_golpes[id] = 0.0
				e.recibir_dano(1, global_position)
