class_name Sombra
extends CharacterBody3D
## EL ÑIOMO SOMBRA (v1.2, orden de Darrin 2026-12-08) — el doble oscuro
## de Ñiomo que lo caza en el mundo 10 (Acantilado del Alba). Mismo
## sprite y mismas animaciones que el jugador, teñidos de sombra casi
## negra con un velo de humo oscuro. Persigue sin descanso mientras la
## llama del mundo 10 esté apagada: camina más rápido que el paso de
## Ñiomo (3,6) pero más despacio que su carrera (5,22) — se le escapa
## CORRIENDO y esquivando, nunca andando. Si lo toca, Ñiomo MUERE
## (señal «tocado»): este mundo sí es letal, a diferencia del trol y
## los hostigadores. Al encenderse la luz, el juego lo desvanece en
## humo (cinemática de victoria) o lo disipa en el mundo (debug).
## Coste: 1 cuerpo + 1 sprite animado + 10 partículas de humo.

signal tocado

const VELOCIDAD := 4.6
const RADIO_TOQUE := 0.8

var jugador: CharacterBody3D = null
var activo := false
var presente := true          # false tras desvanecerse con la luz
var hogar := Vector3(18, 0, -10)

var _sprite: AnimatedSprite3D
var _humo: GPUParticles3D
var _t := 0.0
var _avisado := false        # la señal se emite una sola vez por caza

func _init() -> void:
	collision_layer = 4        # no empuja al jugador: el toque se mide
	collision_mask = 1         # pero sí choca con el mundo
	floor_snap_length = 0.35
	var forma := CapsuleShape3D.new()
	forma.radius = 0.32
	forma.height = 1.0
	var col := CollisionShape3D.new()
	col.shape = forma
	col.position = Vector3(0, 0.5, 0)
	add_child(col)
	# mancha oscura bajo los pies (más densa que la del jugador)
	var mancha := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(0.95, 0.95)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0, 0, 0, 0.5)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plano.material = sm
	mancha.mesh = plano
	mancha.position = Vector3(0, 0.03, 0)
	mancha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mancha)
	# el MISMO cuerpo de Ñiomo, teñido de sombra
	_sprite = AnimatedSprite3D.new()
	_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite.pixel_size = 0.0130
	_sprite.position = Vector3(0, 0.42, 0)
	_sprite.shaded = false
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.modulate = Color(0.06, 0.05, 0.11, 0.94)
	_sprite.sprite_frames = _construir_frames()
	_sprite.animation = "idle_down"
	add_child(_sprite)
	# velo de humo oscuro que lo envuelve (10 partículas, presupuesto suelo)
	_humo = GPUParticles3D.new()
	_humo.amount = 10
	_humo.lifetime = 0.9
	_humo.local_coords = true
	_humo.position = Vector3(0, 0.6, 0)
	_humo.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.45
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 35.0
	pm.gravity = Vector3(0, 0.35, 0)
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.6
	pm.scale_min = 0.7
	pm.scale_max = 1.3
	_humo.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.55, 0.55)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.albedo_texture = load("res://textures/humo.png") as Texture2D
	qm.albedo_color = Color(0.05, 0.04, 0.09, 0.4)
	quad.material = qm
	_humo.draw_pass_1 = quad
	add_child(_humo)
	# susurro posicional de la sombra (sombra.wav, en bucle)
	var voz := AudioStreamPlayer3D.new()
	voz.name = "VozSombra"
	var st := load("res://audio/sombra.wav") as AudioStream
	if st is AudioStreamWAV:
		var w := st as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	voz.stream = st
	voz.volume_db = -14.0
	voz.unit_size = 6.0
	voz.max_distance = 30.0
	add_child(voz)

func _construir_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var rutas := {
		"down": ["res://textures/char_down_0.png", "res://textures/char_down_1.png", "res://textures/char_down_2.png"],
		"up": ["res://textures/char_up_0.png", "res://textures/char_up_1.png", "res://textures/char_up_2.png"],
		"side": ["res://textures/char_side_0.png", "res://textures/char_side_1.png", "res://textures/char_side_2.png"],
	}
	for dir in rutas.keys():
		var texs: Array = rutas[dir]
		var idle: String = "idle_" + str(dir)
		sf.add_animation(idle)
		sf.set_animation_speed(idle, 1.0)
		sf.set_animation_loop(idle, true)
		sf.add_frame(idle, load(texs[0]))
		var walk: String = "walk_" + str(dir)
		sf.add_animation(walk)
		sf.set_animation_speed(walk, 7.0)
		sf.set_animation_loop(walk, true)
		for r in [texs[1], texs[0], texs[2], texs[0]]:
			sf.add_frame(walk, load(r))
	return sf

## Vuelve a su rincón y se queda lista para cazar (al entrar al mundo
## 10 o tras la cinemática de muerte: el nivel vuelve a empezar).
func reiniciar() -> void:
	position = hogar
	velocity = Vector3.ZERO
	_avisado = false
	presente = true
	visible = true
	reset_physics_interpolation()

## La luz la disipa EN EL MUNDO (camino de depuración): una bocanada
## de humo y desaparece hasta que el mundo se reactive sin luz.
func disipar() -> void:
	presente = false
	activo = false
	visible = false

func _physics_process(delta: float) -> void:
	_t += delta
	# balanceo espectral del sprite (flota unos centímetros)
	_sprite.position.y = 0.42 + sin(_t * 2.3) * 0.035
	var voz := get_node_or_null("VozSombra") as AudioStreamPlayer3D
	if not activo or not presente or jugador == null:
		if voz and voz.playing:
			voz.stop()
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		if not is_on_floor():
			velocity.y -= 22.0 * delta
		else:
			velocity.y = -0.5
		move_and_slide()
		return
	if voz and not voz.playing:
		voz.play()
	var hacia := jugador.global_position - global_position
	hacia.y = 0.0
	var dist := hacia.length()
	if dist < RADIO_TOQUE:
		if not _avisado:
			_avisado = true
			tocado.emit()
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		var dir := hacia / dist
		velocity.x = dir.x * VELOCIDAD
		velocity.z = dir.z * VELOCIDAD
		# animación según el eje dominante (mismo criterio que el jugador)
		var anim := "walk_down"
		if absf(dir.x) > absf(dir.z):
			anim = "walk_side"
			_sprite.flip_h = dir.x < 0.0
		elif dir.z < 0.0:
			anim = "walk_up"
		if _sprite.animation != anim:
			_sprite.animation = anim
		_sprite.play()
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = -0.5
	move_and_slide()
