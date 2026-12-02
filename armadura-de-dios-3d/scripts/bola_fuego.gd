extends Node3D

## Bola de fuego del dragón: vuela recta; el escudo de la fe la apaga.

const VELOCIDAD := 10.5

var direccion := Vector3(0, 0, -1)
var _vida_t := 5.0

func _ready() -> void:
	var mat := Util.material_color(Color(1, 0.45, 0.1), Color(1, 0.35, 0.05, 1))
	var mi := MeshInstance3D.new()
	var es := SphereMesh.new()
	es.radius = 0.26
	es.height = 0.52
	es.radial_segments = 10
	es.rings = 6
	es.material = mat
	mi.mesh = es
	add_child(mi)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1, 0.5, 0.15)
	luz.light_energy = 1.4
	luz.omni_range = 3.5
	add_child(luz)

func _physics_process(delta: float) -> void:
	_vida_t -= delta
	position += direccion * VELOCIDAD * delta
	if _vida_t <= 0.0 or position.y < 0.15:
		queue_free()
		return
	var jugador = get_tree().get_first_node_in_group("jugador")
	if jugador:
		var d: Vector3 = jugador.global_position + Vector3(0, 1.0, 0) - global_position
		if d.length() < 0.95:
			jugador.golpe_fuego(global_position)
			queue_free()
