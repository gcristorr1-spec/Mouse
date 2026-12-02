extends CharacterBody2D
class_name Enemigo

var tipo: String = "esqueleto"
var vida: int = 2
var vel: float = 30.0
var dir: int = 1
var min_x: float = 0.0
var max_x: float = 0.0
var base_y: float = 0.0
var t: float = 0.0
var muerto: bool = false
var spr: AnimatedSprite2D

func configurar(p_tipo: String, p_min: float, p_max: float) -> void:
	tipo = p_tipo
	min_x = p_min
	max_x = p_max

func _ready() -> void:
	add_to_group("enemigo")
	base_y = global_position.y
	var datos := {"esqueleto": [24, 32, 2, 30.0, Color(0.9,0.9,0.9)], "duende": [24, 28, 1, 45.0, Color(0.3,0.7,0.3)], "murcielago": [24, 16, 1, 0.0, Color(0.5,0.3,0.6)]}
	var d = datos.get(tipo, datos["esqueleto"])
	vida = int(d[2])
	vel = float(d[3])
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(int(d[0]) - 6, int(d[1]) - 4)
	col.shape = rect
	col.position = Vector2(0, -int(d[1]) / 2.0)
	add_child(col)
	var sf := SpriteFrames.new()
	sf.add_animation("volar")
	sf.set_animation_speed("volar", 6.0)
	for fr in Util.frames_from_strip("res://sprites/%s.png" % ("skeleton" if tipo == "esqueleto" else ("goblin" if tipo == "duende" else "bat")), int(d[0]), int(d[1]), 2, d[4]):
		sf.add_frame("volar", fr)
	spr = AnimatedSprite2D.new()
	spr.sprite_frames = sf
	spr.position = Vector2(0, -int(d[1]) / 2.0)
	spr.play("volar")
	add_child(spr)
	if tipo == "murcielago":
		collision_layer = 2
		collision_mask = 0

func _physics_process(delta: float) -> void:
	if muerto:
		return
	t += delta
	if tipo == "murcielago":
		var jug = get_tree().get_first_node_in_group("jugador")
		if jug and global_position.distance_to(jug.global_position) < 130.0:
			var destino: Vector2 = jug.global_position + Vector2(0, -20)
			global_position = global_position.move_toward(destino, 55.0 * delta)
			global_position.y += sin(t * 6.0) * 12.0 * delta
			if global_position.distance_to(jug.global_position) < 20.0 and jug.has_method("recibir_dano"):
				jug.recibir_dano(global_position)
		else:
			global_position.x = clamp(base_y * 0.0 + global_position.x, min_x, max_x)
			global_position.x += dir * 25.0 * delta
			global_position.y = base_y + sin(t * 4.0) * 8.0
			if global_position.x <= min_x:
				dir = 1
			elif global_position.x >= max_x:
				dir = -1
		spr.flip_h = dir < 0
		return
	if not is_on_floor():
		velocity.y += 900.0 * delta
	velocity.x = dir * vel
	move_and_slide()
	if global_position.x <= min_x:
		dir = 1
	elif global_position.x >= max_x:
		dir = -1
	if is_on_wall():
		dir = -dir
	spr.flip_h = dir < 0

func recibir_golpe() -> void:
	if muerto:
		return
	vida -= 1
	Util.play(self, "res://audio/hit.wav", -6.0)
	if vida <= 0:
		muerto = true
		var tween := create_tween()
		spr.modulate = Color(4, 4, 4)
		tween.tween_property(spr, "modulate:a", 0.0, 0.18)
		tween.tween_callback(queue_free)
	else:
		spr.modulate = Color(3, 3, 3)
		var tw := create_tween()
		tw.tween_property(spr, "modulate", Color.WHITE, 0.15)
