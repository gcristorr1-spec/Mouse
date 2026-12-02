extends CharacterBody2D
class_name Jugador

const VEL := 110.0
const SALTO := -300.0
const GRAVEDAD := 900.0

var corazones: int = 3
var direccion: int = 1
var bloqueando: bool = false
var invulnerable: float = 0.0
var cooldown_ataque: float = 0.0
var tiempo_ataque: float = 0.0
var muerto: bool = false

var spr: AnimatedSprite2D
var area_ataque: Area2D
var forma_ataque: CollisionShape2D
var nivel: Node

func _ready() -> void:
	add_to_group("jugador")
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14, 28)
	col.shape = rect
	col.position = Vector2(0, -14)
	add_child(col)
	spr = AnimatedSprite2D.new()
	spr.position = Vector2(0, -16)
	add_child(spr)
	area_ataque = Area2D.new()
	area_ataque.monitoring = true
	forma_ataque = CollisionShape2D.new()
	var r2 := RectangleShape2D.new()
	r2.size = Vector2(22, 24)
	forma_ataque.shape = r2
	forma_ataque.position = Vector2(20, -14)
	area_ataque.add_child(forma_ataque)
	forma_ataque.disabled = true
	add_child(area_ataque)
	area_ataque.body_entered.connect(_on_ataque_body)
	area_ataque.area_entered.connect(_on_ataque_area)
	_reconstruir_sprites()
	corazones = Juego.corazones_max

func set_b() -> String:
	return "b" if (Juego.piezas.get("coraza", false)) else "a"

func _reconstruir_sprites() -> void:
	var b := set_b()
	var sf := SpriteFrames.new()
	var defs := {"idle": [2, 2.0], "run": [4, 8.0], "jump": [2, 4.0], "attack": [3, 12.0], "block": [1, 1.0], "hurt": [1, 1.0]}
	for nombre in defs.keys():
		sf.add_animation(nombre)
		sf.set_animation_loop(nombre, nombre != "attack" and nombre != "hurt")
		sf.set_animation_speed(nombre, defs[nombre][1])
		var frames = Util.frames_from_strip("res://sprites/knight_%s_%s.png" % [b, nombre], 32, 32, int(defs[nombre][0]), Color(0.8, 0.7, 0.3))
		for fr in frames:
			sf.add_frame(nombre, fr)
	spr.sprite_frames = sf
	spr.play("idle")

func actualizar_set() -> void:
	_reconstruir_sprites()

func _physics_process(delta: float) -> void:
	if muerto:
		return
	if invulnerable > 0.0:
		invulnerable -= delta
		spr.modulate.a = 0.4 if int(invulnerable * 12.0) % 2 == 0 else 1.0
	else:
		spr.modulate.a = 1.0
	if cooldown_ataque > 0.0:
		cooldown_ataque -= delta
	if tiempo_ataque > 0.0:
		tiempo_ataque -= delta
		if tiempo_ataque <= 0.0:
			forma_ataque.disabled = true
	if not is_on_floor():
		velocity.y += GRAVEDAD * delta
	bloqueando = Input.is_action_pressed("bloquear") and Juego.piezas.get("escudo", false) and is_on_floor()
	var dir := 0.0
	if not bloqueando:
		dir = Input.get_axis("izquierda", "derecha")
	velocity.x = dir * VEL if not bloqueando else 0.0
	if dir != 0.0:
		direccion = 1 if dir > 0.0 else -1
		spr.flip_h = direccion < 0
		forma_ataque.position.x = 20 * direccion
	if Input.is_action_just_pressed("saltar") and is_on_floor() and not bloqueando:
		velocity.y = SALTO
		Util.play(self, "res://audio/jump.wav", -10.0)
	if Input.is_action_just_pressed("atacar") and cooldown_ataque <= 0.0 and not bloqueando:
		_atacar()
	move_and_slide()
	# Animación
	if tiempo_ataque > 0.0:
		if spr.animation != "attack":
			spr.play("attack")
	elif bloqueando:
		if spr.animation != "block":
			spr.play("block")
	elif not is_on_floor():
		if spr.animation != "jump":
			spr.play("jump")
	elif dir != 0.0:
		if spr.animation != "run":
			spr.play("run")
	else:
		if spr.animation != "idle":
			spr.play("idle")
	# Daño por contacto con enemigos
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var col = c.get_collider()
		if col and col.is_in_group("enemigo"):
			recibir_dano(col.global_position)

func _atacar() -> void:
	cooldown_ataque = 0.38
	tiempo_ataque = 0.25
	forma_ataque.disabled = false
	spr.play("attack")
	Util.play(self, "res://audio/sword.wav", -8.0)
	# Golpe inmediato a cuerpos ya dentro del área
	await get_tree().physics_frame
	for b in area_ataque.get_overlapping_bodies():
		_golpear(b)
	for a in area_ataque.get_overlapping_areas():
		_golpear_area(a)

func _golpear(b: Object) -> void:
	if b and b.is_in_group("enemigo") and b.has_method("recibir_golpe"):
		b.recibir_golpe()
	if b and b.is_in_group("dragon") and b.has_method("recibir_golpe"):
		b.recibir_golpe()

func _golpear_area(a: Object) -> void:
	if a and a.is_in_group("fireball"):
		var fb = a.get_parent()
		if fb and fb.has_method("destruir"):
			fb.destruir()

func _on_ataque_body(b: Node) -> void:
	if tiempo_ataque > 0.0:
		_golpear(b)

func _on_ataque_area(a: Area2D) -> void:
	if tiempo_ataque > 0.0:
		_golpear_area(a)

func recibir_dano(desde: Vector2) -> void:
	if invulnerable > 0.0 or muerto or bloqueando:
		return
	corazones -= 1
	invulnerable = 1.0
	velocity.x = -direccion * 60.0
	velocity.y = -120.0
	spr.play("hurt")
	Util.play(self, "res://audio/hurt.wav", -6.0)
	if nivel and nivel.has_method("actualizar_hud"):
		nivel.actualizar_hud()
	if corazones <= 0:
		muerto = true
		if nivel and nivel.has_method("game_over"):
			nivel.game_over()

func bloquear_proyectil() -> void:
	# destello del escudo
	var tween := create_tween()
	spr.modulate = Color(2.5, 2.5, 2.5)
	tween.tween_property(spr, "modulate", Color.WHITE, 0.15)
