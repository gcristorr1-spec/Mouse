extends Node3D
## SONDA LLEGADAS (diagnóstico v1.1): para cada mundo y cada puerta,
## calcula el punto EXACTO donde el juego deja a Ñiomo al cruzar hacia
## ese mundo por esa puerta y consulta el espacio físico: ¿la cápsula
## del jugador solapa algún cuerpo sólido (capa 1) al aparecer ahí?

var _juego: Node
var _t := 0
var _wid := 0
var _solapes := 0

func _ready() -> void:
	_juego = load("res://escenas/juego.tscn").instantiate()
	add_child(_juego)
	_juego._we.environment.glow_enabled = false
	_juego._sol.shadow_enabled = false
	for id in _juego._climas.keys():
		(_juego._climas[id] as Node3D).visible = false
	_juego._luciernagas_hub.visible = false

func _llegada_local(p_def: Dictionary) -> Vector3:
	if p_def.has("llegada"):
		return p_def["llegada"]
	var lp: Vector3 = p_def["pos"]
	var hc := Vector2(-lp.x, -lp.z)
	if hc.length() < 0.5:
		hc = Vector2(sin(float(p_def["ry"])), cos(float(p_def["ry"])))
	else:
		hc = hc.normalized()
	return lp + Vector3(hc.x, 0, hc.y) * 2.1

func _physics_process(_delta: float) -> void:
	_t += 1
	if _t < 40:
		return
	if _wid >= 10:
		print("SONDA_LLEGADAS FIN solapes=", _solapes)
		get_tree().quit(1 if _solapes > 0 else 0)
		return
	_wid += 1
	_juego.fijar_mundo(_wid, _juego._defs[_wid]["spawn"])
	var space := get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.0
	for p_def in _juego._defs[_wid]["puertas"]:
		var llegada: Vector3 = _juego.origen(_wid) + _llegada_local(p_def) + Vector3(0, 0.5, 0)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		q.transform = Transform3D(Basis(), llegada)
		q.collision_mask = 1
		q.collide_with_bodies = true
		q.collide_with_areas = false
		var hits := space.intersect_shape(q, 8)
		if hits.is_empty():
			print("SONDA_LLEGADAS W", _wid, " puerta ", p_def["tag"], ": libre")
		else:
			_solapes += 1
			var nombres := ""
			for h in hits:
				var c = h["collider"]
				nombres += " [" + (c.get_path() as String).trim_prefix("/root/") + "]"
			print("SONDA_LLEGADAS W", _wid, " puerta ", p_def["tag"], ": SOLAPA", nombres, " en ", llegada)
	_t = 0
