class_name Troll
extends CharacterBody3D
## EL TROL GIGANTE de Nieve Alta (mundo 4). Patrulla; si ve a Ñiomo lo
## persigue (más rápido que andando, más lento que corriendo); si Ñiomo se
## mete en un árbol hueco, lo busca, se rinde y se va a dormir bajo su pino
## (Zzz): dormido es la ventana segura. Correr junto a él lo despierta.
## Atrapar = abrazo amable: el juego devuelve a Ñiomo a la entrada del mundo.

signal atrapado

const VEL_PATRULLA := 1.3
const VEL_BUSQUEDA := 2.3
const VEL_PERSECUCION := 4.35
const VEL_SIESTA := 2.6
const RADIO_VISION := 9.5
const RADIO_ATRAPE := 1.5
const T_BUSQUEDA := 4.5
const T_SIESTA := 20.0

var estado := "patrulla"
var jugador: Jugador
var patrulla: Array = []        # posiciones GLOBALES
var siesta := Vector3.ZERO      # posición GLOBAL
var activo := false

var _idx := 0
var _t_estado := 0.0
var _t_sin_ver := 0.0
var _ultima_vista := Vector3.ZERO
var _destino_busqueda := Vector3.ZERO
var _raiz: Node3D
var _brazo_i: MeshInstance3D
var _brazo_d: MeshInstance3D
var _etiqueta: Label3D
var _zzz: Label3D
var _t := 0.0
var _t_zzz := 0.0   # v1.2.1: el Zzz se refresca a ~8 Hz, no por frame
var _tumbado := 0.0  # 0 de pie, 1 tumbado

func _mat(color: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m

func _caja(padre: Node, pos: Vector3, tam: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	bm.material = material
	mi.mesh = bm
	mi.position = pos
	padre.add_child(mi)
	return mi

func _esfera(padre: Node, pos: Vector3, r: float, material: Material, sy := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 12
	sm.rings = 8
	sm.material = material
	mi.mesh = sm
	mi.position = pos
	mi.scale.y = sy
	padre.add_child(mi)
	return mi

func _init() -> void:
	collision_layer = 1
	collision_mask = 1
	floor_snap_length = 0.35
	var forma := CapsuleShape3D.new()
	forma.radius = 0.55
	forma.height = 2.4
	var col := CollisionShape3D.new()
	col.shape = forma
	col.position = Vector3(0, 1.2, 0)
	add_child(col)

	_raiz = Node3D.new()
	add_child(_raiz)
	var piel := _mat(Color(0.52, 0.58, 0.48))
	var pelo := _mat(Color(0.42, 0.48, 0.56))
	var ropa := _mat(Color(0.35, 0.3, 0.38))
	var oscuro := _mat(Color(0.1, 0.1, 0.12))
	# piernas y pies grandes
	_caja(_raiz, Vector3(-0.32, 0.4, 0), Vector3(0.44, 0.8, 0.44), ropa)
	_caja(_raiz, Vector3(0.32, 0.4, 0), Vector3(0.44, 0.8, 0.44), ropa)
	_caja(_raiz, Vector3(-0.32, 0.08, 0.12), Vector3(0.5, 0.16, 0.7), oscuro)
	_caja(_raiz, Vector3(0.32, 0.08, 0.12), Vector3(0.5, 0.16, 0.7), oscuro)
	# torso enorme con barriga
	_caja(_raiz, Vector3(0, 1.5, 0), Vector3(1.5, 1.35, 0.95), pelo)
	_esfera(_raiz, Vector3(0, 1.35, 0.3), 0.62, piel, 1.1)
	# brazos largos
	_brazo_i = _caja(_raiz, Vector3(-0.98, 1.45, 0), Vector3(0.36, 1.5, 0.36), pelo)
	_brazo_i.position.y = 1.45
	_brazo_d = _caja(_raiz, Vector3(0.98, 1.45, 0), Vector3(0.36, 1.5, 0.36), pelo)
	_esfera(_raiz, Vector3(-0.98, 0.62, 0), 0.24, piel)
	_esfera(_raiz, Vector3(0.98, 0.62, 0), 0.24, piel)
	# garrote en la mano derecha
	var garrote := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.09
	cm.bottom_radius = 0.16
	cm.height = 1.1
	cm.radial_segments = 8
	cm.material = _mat(Color(0.45, 0.33, 0.2))
	garrote.mesh = cm
	garrote.position = Vector3(0.98, 0.75, 0.25)
	garrote.rotation.x = deg_to_rad(70)
	_raiz.add_child(garrote)
	# cabeza: cara ancha, nariz grande, orejas, cejas, mechón
	_esfera(_raiz, Vector3(0, 2.62, 0), 0.54, piel)
	_caja(_raiz, Vector3(0, 2.5, 0.48), Vector3(0.3, 0.34, 0.22), piel)  # nariz
	_esfera(_raiz, Vector3(-0.56, 2.66, 0), 0.14, piel)
	_esfera(_raiz, Vector3(0.56, 2.66, 0), 0.14, piel)
	_esfera(_raiz, Vector3(-0.2, 2.72, 0.47), 0.07, oscuro)  # ojos
	_esfera(_raiz, Vector3(0.2, 2.72, 0.47), 0.07, oscuro)
	_caja(_raiz, Vector3(0, 2.86, 0.46), Vector3(0.62, 0.12, 0.1), oscuro)  # cejijunto
	_esfera(_raiz, Vector3(0, 3.14, 0), 0.2, oscuro, 1.3)  # mechón

	_etiqueta = Label3D.new()
	_etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiqueta.no_depth_test = true
	_etiqueta.font_size = 96
	_etiqueta.modulate = Color(1.0, 0.85, 0.3)
	_etiqueta.outline_size = 12
	_etiqueta.outline_modulate = Color(0.2, 0.1, 0.0)
	_etiqueta.position = Vector3(0, 3.7, 0)
	_etiqueta.text = ""
	add_child(_etiqueta)
	_zzz = Label3D.new()
	_zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_zzz.no_depth_test = true
	_zzz.font_size = 72
	_zzz.modulate = Color(0.75, 0.85, 1.0)
	_zzz.outline_size = 10
	_zzz.outline_modulate = Color(0.05, 0.08, 0.2)
	_zzz.position = Vector3(0.5, 3.3, 0)
	_zzz.text = "Zzz"
	_zzz.visible = false
	add_child(_zzz)

## Reinicio para el menú de pausa («Reiniciar misión»): vuelve al inicio
## de su patrulla, despierto y en estado de patrulla, sin memoria de caza.
func reiniciar() -> void:
	_idx = 0
	_t_estado = 0.0
	_t_sin_ver = 0.0
	_tumbado = 0.0
	velocity = Vector3.ZERO
	if not patrulla.is_empty():
		_ultima_vista = patrulla[0]
		# patrulla viene en GLOBALES; `position` es local a la raíz del mundo
		var destino: Vector3 = patrulla[0]
		var padre := get_parent() as Node3D
		if padre != null:
			destino -= padre.global_position
		position = destino
		rotation.y = 0.0
	_cambiar("patrulla")

func _veo_al_jugador() -> bool:
	if jugador == null or jugador.escondido:
		return false
	var d := global_position.distance_to(jugador.global_position)
	if d > RADIO_VISION:
		return false
	var desde := global_position + Vector3(0, 2.5, 0)
	var hasta := jugador.global_position + Vector3(0, 0.5, 0)
	var q := PhysicsRayQueryParameters3D.create(desde, hasta)
	q.collision_mask = 1
	q.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty()

func _mover_hacia(destino: Vector3, vel: float, delta: float) -> void:
	var d := Vector2(destino.x - global_position.x, destino.z - global_position.z)
	if d.length() > 0.15:
		velocity.x = d.normalized().x * vel
		velocity.z = d.normalized().y * vel
		var yaw := lerp_angle(rotation.y, atan2(d.x, d.y), 8.0 * delta)
		rotation.y = yaw
	else:
		velocity.x = move_toward(velocity.x, 0.0, vel * 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, vel * 8.0 * delta)
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = -0.1
	move_and_slide()
	# vaivén de brazos al andar (la altura de la raíz la fija _physics_process)
	var andando := Vector2(velocity.x, velocity.z).length() > 0.3 and estado != "dormido"
	var paso := 5.2 if estado == "persecucion" else 3.4
	_brazo_i.rotation.x = sin(_t * paso) * 0.45 if andando else 0.0
	_brazo_d.rotation.x = -sin(_t * paso) * 0.45 if andando else 0.0

func _cambiar(nuevo: String) -> void:
	estado = nuevo
	_t_estado = 0.0
	match nuevo:
		"persecucion":
			_etiqueta.text = "!"
			_t_sin_ver = 0.0
		"busqueda":
			_etiqueta.text = "?"
			_destino_busqueda = _ultima_vista
		"dormido":
			_zzz.visible = true
			_etiqueta.text = ""
		_:
			_etiqueta.text = ""
	if nuevo != "dormido":
		_zzz.visible = false

func _physics_process(delta: float) -> void:
	_t += delta
	if not activo or jugador == null:
		velocity = Vector3.ZERO
		return
	_t_estado += delta
	# tumbarse / levantarse
	var meta_tumbado := 1.0 if estado == "dormido" else 0.0
	_tumbado = move_toward(_tumbado, meta_tumbado, delta * 1.6)
	_raiz.rotation.x = -_tumbado * deg_to_rad(78)
	_raiz.position.y = _tumbado * 0.25 + (absf(sin(_t * 3.4)) * 0.07 if estado != "dormido" and Vector2(velocity.x, velocity.z).length() > 0.3 else 0.0)
	if estado == "dormido":
		# v1.2.1: tocar modulate/posición de un Label3D cada frame de
		# física obliga a re-subir su textura en algunos drivers móvil;
		# a ~8 Hz el parpadeo se ve igual y el coste desaparece.
		_t_zzz += delta
		if _t_zzz >= 0.12:
			_t_zzz = 0.0
			_zzz.position.y = 1.6 + sin(_t * 1.4) * 0.15
			_zzz.modulate.a = 0.65 + 0.35 * sin(_t * 2.2)

	match estado:
		"patrulla":
			if patrulla.is_empty():
				return
			var dest: Vector3 = patrulla[_idx]
			if global_position.distance_to(dest) < 0.9:
				_idx = (_idx + 1) % patrulla.size()
			_mover_hacia(dest, VEL_PATRULLA, delta)
			if _veo_al_jugador():
				_ultima_vista = jugador.global_position
				_cambiar("persecucion")
		"persecucion":
			if jugador.escondido:
				_t_sin_ver += delta
			elif _veo_al_jugador():
				_ultima_vista = jugador.global_position
				_t_sin_ver = 0.0
			else:
				_t_sin_ver += delta
			_mover_hacia(_ultima_vista if jugador.escondido else jugador.global_position, VEL_PERSECUCION, delta)
			if global_position.distance_to(jugador.global_position) < RADIO_ATRAPE and not jugador.escondido:
				atrapado.emit()
				_ultima_vista = global_position
				_cambiar("busqueda")
			elif _t_sin_ver > 1.2 and global_position.distance_to(_ultima_vista) < 1.1:
				_cambiar("busqueda")
			elif _t_sin_ver > 4.0:
				_cambiar("busqueda")
		"busqueda":
			if global_position.distance_to(_destino_busqueda) > 1.0:
				_mover_hacia(_destino_busqueda, VEL_BUSQUEDA, delta)
			else:
				velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
				velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
				rotation.y += delta * 0.9  # mira alrededor
				if not is_on_floor():
					velocity.y -= 22.0 * delta
				move_and_slide()
			if _veo_al_jugador():
				_ultima_vista = jugador.global_position
				_cambiar("persecucion")
			elif _t_estado > T_BUSQUEDA:
				_cambiar("a_dormir")
		"a_dormir":
			if global_position.distance_to(siesta) > 0.8:
				_mover_hacia(siesta, VEL_SIESTA, delta)
			else:
				velocity = Vector3(0, velocity.y, 0)
				_cambiar("dormido")
		"dormido":
			velocity.x = 0.0
			velocity.z = 0.0
			if not is_on_floor():
				velocity.y -= 22.0 * delta
			move_and_slide()
			var d := global_position.distance_to(jugador.global_position)
			var corriendo_cerca := d < 3.5 and jugador.corriendo and Vector2(jugador.velocity.x, jugador.velocity.z).length() > 1.0
			if corriendo_cerca or _t_estado > T_SIESTA:
				_cambiar("persecucion" if _veo_al_jugador() else "patrulla")
				if estado == "persecucion":
					_ultima_vista = jugador.global_position
