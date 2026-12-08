class_name Camara
extends Camera3D
## Cámara HD-2D de «Aldea Serena» (ver CONTRATO.md, sección «Cámara»).
## Offset fijo inclinado; la posición se limita al mundo activo vía `fijar_origen`.

const OFFSET := Vector3(0, 7.4, 9.8)
const MIRA := Vector3(0, 0.3, -1.6)

var _origen := Vector3.ZERO

func _init() -> void:
	fov = 42.0
	near = 0.1
	far = 120.0

func fijar_origen(o: Vector3) -> void:
	_origen = o

func seguir(objetivo: Vector3, delta: float) -> void:
	var deseada := objetivo + OFFSET
	deseada.x = clampf(deseada.x, _origen.x - 13.0, _origen.x + 13.0)
	deseada.z = clampf(deseada.z, _origen.z - 2.0, _origen.z + 10.0)
	var peso := 1.0 - exp(-4.0 * delta)
	global_position = global_position.lerp(deseada, peso)
	var mira := objetivo + MIRA
	if global_position.distance_squared_to(mira) > 0.0001:
		look_at(mira)

func menu_pos(t: float) -> void:
	global_position = _origen + Vector3(sin(t * 0.05) * 6.0, 6.5, 11.5)
	var mira := _origen + Vector3(0, 0.8, -4)
	if global_position.distance_squared_to(mira) > 0.0001:
		look_at(mira)
