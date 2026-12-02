extends Node3D

## Dragón pequeño de la arena final: escupe bolas de fuego cada ~2 s contra el
## caballero. Derrotable a espadazos y con la espada lanzada.

var vida := 10
var vida_max := 10
var radio := 2.0

var _visual: Node3D
var _cabeza: Node3D
var _ala_i: MeshInstance3D
var _ala_d: MeshInstance3D
var _fuego_t := 1.2
var _herido_t := 0.0
var _muriendo := 0.0
var activo := true

func _ready() -> void:
	add_to_group("enemigos")
	_construir()

func _construir() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var escama := Util.material("escama")
	var ala := Util.material("ala")
	var oro := Util.material("oro")
	# cuerpo y cola
	_visual.add_child(Util.caja(Vector3(3.4, 1.9, 2.0), escama, Vector3(0, 1.5, 0)))
	_visual.add_child(Util.caja(Vector3(1.6, 1.1, 1.2), escama, Vector3(2.2, 1.1, 0)))
	_visual.add_child(Util.caja(Vector3(1.4, 0.7, 0.8), escama, Vector3(3.6, 0.8, 0)))
	# patas
	for sx in [-1.1, 1.1]:
		for sz in [-0.75, 0.75]:
			_visual.add_child(Util.caja(Vector3(0.55, 1.0, 0.55), escama, Vector3(sx, 0.5, sz)))
	# cuello y cabeza (mira hacia -X, por donde llega el caballero)
	_visual.add_child(Util.caja(Vector3(1.3, 1.6, 1.1), escama, Vector3(-1.9, 2.4, 0)))
	_cabeza = Node3D.new()
	_cabeza.position = Vector3(-2.9, 3.1, 0)
	_visual.add_child(_cabeza)
	_cabeza.add_child(Util.caja(Vector3(1.5, 0.85, 1.0), escama, Vector3(-0.4, 0, 0)))
	_cabeza.add_child(Util.caja(Vector3(0.5, 0.35, 0.7), escama, Vector3(-1.25, -0.2, 0)))
	var ojo := Util.material_color(Color(1, 0.75, 0.15), Color(1, 0.6, 0.1, 1))
	_cabeza.add_child(Util.caja(Vector3(0.12, 0.12, 0.05), ojo, Vector3(-0.5, 0.15, 0.52)))
	_cabeza.add_child(Util.caja(Vector3(0.12, 0.12, 0.05), ojo, Vector3(-0.5, 0.15, -0.52)))
	_cabeza.add_child(Util.caja(Vector3(0.16, 0.5, 0.16), oro, Vector3(0.25, 0.6, 0.3)))
	_cabeza.add_child(Util.caja(Vector3(0.16, 0.5, 0.16), oro, Vector3(0.25, 0.6, -0.3)))
	# alas moradas (más pequeñas e inclinadas, que se lean como alas)
	_ala_i = Util.caja(Vector3(2.0, 0.1, 1.25), ala, Vector3(0.35, 2.85, 1.35))
	_ala_d = Util.caja(Vector3(2.0, 0.1, 1.25), ala, Vector3(0.35, 2.85, -1.35))
	_ala_i.rotation.z = 0.22
	_ala_d.rotation.z = 0.22
	_visual.add_child(_ala_i)
	_visual.add_child(_ala_d)
	# cuerpo físico para no atravesarlo
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(3.6, 2.6, 2.2)
	cs.shape = forma
	cs.position = Vector3(0, 1.3, 0)
	sb.add_child(cs)
	add_child(sb)

func _process(delta: float) -> void:
	if vida <= 0:
		_muriendo += delta
		_visual.rotation.z = lerpf(_visual.rotation.z, 0.5, 0.05)
		_visual.position.y = -_muriendo * 0.5
		return
	var t := Time.get_ticks_msec() / 1000.0
	_ala_i.rotation.x = sin(t * 2.2) * 0.35
	_ala_d.rotation.x = -sin(t * 2.2) * 0.35
	if _herido_t > 0.0:
		_herido_t -= delta
		_visual.position.x = sin(_herido_t * 55.0) * 0.05
	if not activo:
		return
	var jugador = get_tree().get_first_node_in_group("jugador")
	if jugador == null:
		return
	# la cabeza sigue al caballero
	var hacia: Vector3 = jugador.global_position - global_position
	_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(hacia.z, -hacia.x), 0.04)
	_fuego_t -= delta
	if _fuego_t <= 0.0 and hacia.length() < 24.0:
		_fuego_t = 2.0
		_escupir(jugador)

func _escupir(jugador: Node3D) -> void:
	var bola = preload("res://scripts/bola_fuego.gd").new()
	var boca: Vector3 = _cabeza.global_position + Vector3(-1.2, -0.2, 0).rotated(Vector3.UP, _visual.rotation.y)
	bola.position = boca
	var meta: Vector3 = jugador.global_position + Vector3(0, 1.0, 0)
	bola.direccion = (meta - boca).normalized()
	get_parent().add_child(bola)

func recibir_dano(cantidad: int, _origen: Vector3) -> void:
	if vida <= 0:
		return
	vida -= cantidad
	_herido_t = 0.25
	if vida <= 0:
		activo = false
		var mundo = get_tree().get_first_node_in_group("mundo")
		if mundo:
			mundo.prueba_superada()
