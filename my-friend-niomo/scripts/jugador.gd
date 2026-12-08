class_name Jugador
extends CharacterBody3D
## Jugador de «Aldea Serena» (ver CONTRATO.md, sección «Jugador»).
## Sprite billboard 2D sobre cuerpo 3D; el juego rellena `entrada` desde la
## palanca y activa/desactiva con `activo`.

const VELOCIDAD := 3.6
const GRAVEDAD := 22.0
const SALTO := 7.6   # arco ≈1,3 m con la gravedad de la casa
const UMBRAL := 0.12

var entrada: Vector2 = Vector2.ZERO
var activo: bool = false
var corriendo: bool = false
var escondido: bool = false
var direccion: String = "down"
var _salto_pedido := false

var _sprite: AnimatedSprite3D

# --- red anti-atascos (v1.1) ---
# Si con la palanca empujando Ñiomo avanza mucho menos de lo esperado
# durante 0,5 s (enganchado en una esquina, una cuña entre dos colisiones
# o de frente contra una cara plana), la red lo libera sola: mini-salto
# y empuje desviado ±40° durante unos frames, alternando el lado.
var _at_ventana := 0.0
var _at_pos := Vector3.ZERO
var _at_lado := 1.0
var _at_dir := Vector2.ZERO
var _at_t := 0.0
var _at_salto := false
var _at_ventanas := 0
## Cuántas veces ha actuado la red (lo leen las pruebas).
var desatascos := 0

func _init() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.35

	var forma := CapsuleShape3D.new()
	forma.radius = 0.32
	forma.height = 1.0
	var col := CollisionShape3D.new()
	col.shape = forma
	col.position = Vector3(0, 0.5, 0)
	add_child(col)

	# Sombra suave (blob) plana sobre el suelo; no rota con el cuerpo.
	var sombra := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(0.78, 0.78)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0, 0, 0, 0.25)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plano.material = sm
	sombra.mesh = plano
	sombra.position = Vector3(0, 0.02, 0)
	sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sombra)

	_sprite = AnimatedSprite3D.new()
	_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite.pixel_size = 0.0130
	_sprite.position = Vector3(0, 0.42, 0)
	_sprite.shaded = false
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.sprite_frames = _construir_frames()
	_sprite.animation = "idle_down"
	add_child(_sprite)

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
		var t0: Texture2D = load(texs[0])
		var t1: Texture2D = load(texs[1])
		var t2: Texture2D = load(texs[2])
		var idle: String = "idle_" + str(dir)
		sf.add_animation(idle)
		sf.set_animation_speed(idle, 1.0)
		sf.set_animation_loop(idle, true)
		sf.add_frame(idle, t0)
		var walk: String = "walk_" + str(dir)
		sf.add_animation(walk)
		sf.set_animation_speed(walk, 7.0)
		sf.set_animation_loop(walk, true)
		sf.add_frame(walk, t1)
		sf.add_frame(walk, t0)
		sf.add_frame(walk, t2)
		sf.add_frame(walk, t0)
	return sf

func teletransportar(pos: Vector3, mirando_yaw: float) -> void:
	global_position = pos
	rotation.y = mirando_yaw
	velocity = Vector3.ZERO
	reset_physics_interpolation()

## Pide un salto: se ejecuta en el próximo tick si está en el suelo.
func saltar() -> void:
	_salto_pedido = true

func _physics_process(delta: float) -> void:
	var moviendo := false
	if activo and Input.is_key_pressed(KEY_SPACE):
		_salto_pedido = true
	# dirección efectiva: la de la palanca, o la desviada de la red
	var dir_ef := entrada
	if _at_t > 0.0:
		_at_t -= delta
		dir_ef = _at_dir
	if activo and dir_ef.length() > UMBRAL:
		var v := VELOCIDAD * (1.45 if corriendo else 1.0)
		velocity.x = dir_ef.x * v
		velocity.z = dir_ef.y * v
		moviendo = true
	else:
		velocity.x = move_toward(velocity.x, 0.0, VELOCIDAD * 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, VELOCIDAD * 10.0 * delta)
	if not is_on_floor():
		velocity.y -= GRAVEDAD * delta
	elif _at_salto:
		velocity.y = SALTO * 0.45
		_at_salto = false
	elif _salto_pedido:
		velocity.y = SALTO
		_salto_pedido = false
	else:
		velocity.y = -0.1
	move_and_slide()
	_vigilar_atasco(delta)
	_actualizar_animacion(moviendo)

## Red anti-atascos: mide el avance real contra el esperado mientras la
## palanca empuja en el suelo; si Ñiomo está enganchado, lo desengancha.
func _vigilar_atasco(delta: float) -> void:
	var empujando := activo and entrada.length() > UMBRAL and _at_t <= 0.0
	if not empujando or not is_on_floor():
		_at_ventana = 0.0
		_at_ventanas = 0
		_at_pos = global_position
		return
	if _at_ventana == 0.0:
		_at_pos = global_position
	_at_ventana += delta
	if _at_ventana >= 0.5:
		var v := VELOCIDAD * (1.45 if corriendo else 1.0)
		var esperado := v * _at_ventana * entrada.length()
		var avance := Vector2(global_position.x - _at_pos.x,
			global_position.z - _at_pos.z).length()
		if avance < esperado * 0.30:
			# Escalada en dos pasos: primero SOLO desviar el empuje (así,
			# contra un muro, Ñiomo se desliza en vez de saltarlo: los
			# muros bajos de 0,52 m deben seguir bloqueando); si ni con
			# el desvío sale (cuña verdadera), se añade el mini-salto,
			# bajo a propósito para no coronar esos muros.
			_at_ventanas += 1
			_at_dir = entrada.normalized().rotated(deg_to_rad(40.0) * _at_lado)
			_at_lado = -_at_lado
			_at_t = 0.22
			if _at_ventanas >= 2:
				_at_salto = true
				_at_ventanas = 0
			desatascos += 1
		else:
			_at_ventanas = 0
		_at_ventana = 0.0
		_at_pos = global_position

func _actualizar_animacion(moviendo: bool) -> void:
	if moviendo:
		if absf(entrada.x) > absf(entrada.y):
			direccion = "side"
			_sprite.flip_h = entrada.x < 0.0
		elif entrada.y > 0.0:
			direccion = "down"
		else:
			direccion = "up"
	var anim := ("walk_" if moviendo else "idle_") + direccion
	if _sprite.animation != anim:
		_sprite.play(anim)
	_sprite.speed_scale = 1.45 if (corriendo and moviendo) else 1.0
