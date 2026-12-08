class_name Tren
extends Node3D
## El tren de la aldea (mundo 1): patrón Path3D/PathFollow3D (ver
## INVESTIGACION-GITHUB-HD2D.md §4). La vía recta cruza el hub por z = 13.9.
## Pasa cada ~30-45 s: silbato, humo, y un Area3D por vagón que aparta al
## jugador de la vía (nunca lo atraviesa).

const Z_VIA := 13.9
const VELOCIDAD := 6.5
const SEPARACION := 4.3

var activo := false
var _via: Path3D
var _cabeza: PathFollow3D
var _seguidores: Array[PathFollow3D] = []
var _areas: Array[Area3D] = []
var _estado := "espera"
var _reloj := 14.0
var _audio: AudioStreamPlayer3D
var _jugador: Node3D

func _mat(color: Color, metal := 0.0, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = rough
	return m

func _caja(padre: Node, pos: Vector3, tam: Vector3, material: Material, rz := 0.0, rx := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	bm.material = material
	mi.mesh = bm
	mi.position = pos
	mi.rotation.z = rz
	mi.rotation.x = rx
	padre.add_child(mi)
	return mi

func _cil(padre: Node, pos: Vector3, radio: float, alto: float, material: Material, eje_x := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radio
	cm.bottom_radius = radio
	cm.height = alto
	cm.radial_segments = 12
	cm.material = material
	mi.mesh = cm
	mi.position = pos
	if eje_x:
		mi.rotation.z = deg_to_rad(90)
	padre.add_child(mi)
	return mi

func _ruedas(padre: Node, xs: Array, radio: float) -> void:
	var m := _mat(Color(0.1, 0.1, 0.12), 0.4, 0.5)
	for x in xs:
		for z in [-0.82, 0.82]:
			var r := _cil(padre, Vector3(x, radio, z), radio, 0.12, m)
			r.rotation.x = deg_to_rad(90)

func _area_vagon(padre: Node, largo: float) -> void:
	var a := Area3D.new()
	a.collision_layer = 4
	a.collision_mask = 2
	var col := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(largo + 0.5, 2.4, 2.6)
	col.shape = f
	col.position = Vector3(0, 1.2, 0)
	a.add_child(col)
	padre.add_child(a)
	_areas.append(a)

func _locomotora() -> Node3D:
	var r := Node3D.new()
	var verde := _mat(Color(0.13, 0.28, 0.19), 0.25, 0.5)
	var negro := _mat(Color(0.08, 0.08, 0.1), 0.3, 0.55)
	var dorado := _mat(Color(0.8, 0.6, 0.25), 0.6, 0.35)
	_caja(r, Vector3(0, 0.62, 0), Vector3(3.7, 0.3, 1.6), negro)
	_cil(r, Vector3(0.55, 1.25, 0), 0.58, 2.3, verde, true)
	_cil(r, Vector3(1.45, 1.95, 0), 0.16, 0.55, negro)
	_cil(r, Vector3(0.75, 1.92, 0), 0.24, 0.28, dorado)
	_caja(r, Vector3(-1.15, 1.45, 0), Vector3(1.3, 1.7, 1.7), verde)
	_caja(r, Vector3(-1.15, 2.42, 0), Vector3(1.5, 0.14, 1.9), negro)
	_caja(r, Vector3(-1.15, 1.75, 0.87), Vector3(0.8, 0.6, 0.04),
		_mat(Color(1.0, 0.75, 0.4), 0.0, 0.3))
	var pala := _caja(r, Vector3(1.95, 0.35, 0), Vector3(0.7, 0.6, 1.5), _mat(Color(0.45, 0.2, 0.15), 0.2, 0.6))
	pala.rotation.z = deg_to_rad(-28)
	_ruedas(r, [-1.2, 0.1, 1.25], 0.44)
	_area_vagon(r, 3.7)
	# humo
	var humo := GPUParticles3D.new()
	humo.amount = 26
	humo.lifetime = 1.5
	humo.position = Vector3(1.45, 2.3, 0)
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(-0.4, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 1.4
	pm.initial_velocity_max = 2.0
	pm.gravity = Vector3(-0.4, 0.5, 0)
	pm.scale_min = 0.35
	pm.scale_max = 0.6
	var grad := Gradient.new()
	grad.set_color(0, Color(0.92, 0.92, 0.94, 0.0))
	grad.add_point(0.25, Color(0.9, 0.9, 0.92, 0.38))
	grad.set_color(1, Color(0.85, 0.85, 0.88, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 0.7)
	var qm := StandardMaterial3D.new()
	qm.albedo_texture = _textura_punto()
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = qm
	humo.draw_pass_1 = quad
	r.add_child(humo)
	_audio = AudioStreamPlayer3D.new()
	_audio.stream = load("res://audio/tren.wav")
	_audio.max_distance = 60.0
	_audio.position = Vector3(0, 1.5, 0)
	r.add_child(_audio)
	return r

func _vagon(color: Color, abierto := false) -> Node3D:
	var r := Node3D.new()
	_caja(r, Vector3(0, 0.6, 0), Vector3(3.4, 0.28, 1.6), _mat(Color(0.1, 0.1, 0.11), 0.3, 0.55))
	if abierto:
		var m := _mat(color, 0.05, 0.8)
		_caja(r, Vector3(0, 1.0, -0.78), Vector3(3.3, 1.1, 0.1), m)
		_caja(r, Vector3(0, 1.0, 0.78), Vector3(3.3, 1.1, 0.1), m)
		_caja(r, Vector3(-1.6, 1.0, 0), Vector3(0.1, 1.1, 1.5), m)
		_caja(r, Vector3(1.6, 1.0, 0), Vector3(0.1, 1.1, 1.5), m)
		_caja(r, Vector3(-0.7, 1.15, 0.2), Vector3(1.1, 0.9, 1.0), _mat(Color(0.55, 0.4, 0.25), 0, 0.9))
		_cil(r, Vector3(0.8, 1.2, -0.2), 0.42, 0.95, _mat(Color(0.4, 0.28, 0.18), 0, 0.85))
	else:
		_caja(r, Vector3(0, 1.5, 0), Vector3(3.3, 1.6, 1.7), _mat(color, 0.05, 0.8))
		_caja(r, Vector3(0, 2.38, 0), Vector3(3.5, 0.12, 1.9), _mat(Color(0.16, 0.15, 0.16), 0.2, 0.6))
	_ruedas(r, [-1.15, 1.15], 0.4)
	_area_vagon(r, 3.4)
	return r

func _textura_punto() -> Texture2D:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)

func _ready() -> void:
	_via = Path3D.new()
	var curva := Curve3D.new()
	curva.add_point(Vector3(-38, 0.1, Z_VIA))
	curva.add_point(Vector3(38, 0.1, Z_VIA))
	_via.curve = curva
	add_child(_via)
	_cabeza = _crear_seguidor(_locomotora())
	_seguidores.append(_crear_seguidor(_vagon(Color(0.5, 0.3, 0.2))))
	_seguidores.append(_crear_seguidor(_vagon(Color(0.25, 0.35, 0.5), true)))
	_seguidores.append(_crear_seguidor(_vagon(Color(0.55, 0.45, 0.3))))
	visible = false
	set_physics_process(true)

func _crear_seguidor(carro: Node3D) -> PathFollow3D:
	var s := PathFollow3D.new()
	s.rotation_mode = PathFollow3D.ROTATION_ORIENTED
	s.loop = false
	_via.add_child(s)
	s.add_child(carro)
	s.progress = 0.0
	return s

func _physics_process(delta: float) -> void:
	if not activo:
		return
	match _estado:
		"espera":
			_reloj -= delta
			if _reloj <= 0.0:
				_estado = "cruzando"
				visible = true
				if _audio and not _audio.playing:
					_audio.play()
		"cruzando":
			_cabeza.progress += VELOCIDAD * delta
			for i in range(_seguidores.size()):
				_seguidores[i].progress = maxf(0.0, _cabeza.progress - SEPARACION * float(i + 1))
			_apartar_jugador(delta)
			if _seguidores[-1].progress >= 76.0:
				_estado = "espera"
				_reloj = randf_range(26.0, 42.0)
				_cabeza.progress = 0.0
				for s in _seguidores:
					s.progress = 0.0
				visible = false

func _apartar_jugador(delta: float) -> void:
	if _jugador == null:
		_jugador = get_tree().get_first_node_in_group("jugador") as Node3D
	if _jugador == null:
		return
	for a in _areas:
		if a.get_overlapping_bodies().has(_jugador):
			# Empuje SEGURO para la física (v1.1): antes se teletransportaba
			# la posición y el tren podía incrustar a Ñiomo en una pared o
			# una valla (de ahí algunos «se queda pegado»). Ahora el empuje
			# va con move_and_collide del propio cuerpo: si algo bloquea,
			# Ñiomo se desliza o se queda, nunca atraviesa ni se incrusta.
			var cuerpo := _jugador as CharacterBody3D
			if cuerpo == null:
				return
			var p: Vector3 = cuerpo.global_position
			var lado := 1.0 if p.z >= global_position.z + Z_VIA else -1.0
			var destino_z := global_position.z + Z_VIA + lado * 2.3
			var dz := move_toward(p.z, destino_z, 7.0 * delta) - p.z
			if absf(dz) > 0.0001:
				cuerpo.move_and_collide(Vector3(0, 0, dz))
			return
