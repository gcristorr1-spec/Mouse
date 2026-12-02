extends CharacterBody2D
class_name Dragon

var vida: int = 6
var vida_max: int = 6
var mundo: int = 1
var activo: bool = false
var muerto: bool = false
var t: float = 0.0
var t_disparo: float = 0.0
var centro: Vector2
var spr: AnimatedSprite2D
var barra: ProgressBar
var nivel: Node
signal derrotado

func _ready() -> void:
	add_to_group("dragon")
	centro = global_position
	vida_max = [6, 9, 14][mundo - 1]
	vida = vida_max
	var dims := {1: Vector2(128, 96), 2: Vector2(160, 112), 3: Vector2(192, 128)}
	var d: Vector2 = dims[mundo]
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = d * 0.8
	col.shape = rect
	col.position = Vector2(0, -d.y / 2.0)
	add_child(col)
	var sf := SpriteFrames.new()
	sf.add_animation("volar")
	sf.set_animation_speed("volar", 4.0)
	for fr in Util.frames_from_strip("res://sprites/dragon%d.png" % mundo, int(d.x), int(d.y), 2, Color(0.7, 0.2, 0.2)):
		sf.add_frame("volar", fr)
	spr = AnimatedSprite2D.new()
	spr.sprite_frames = sf
	spr.position = Vector2(0, -d.y / 2.0)
	spr.play("volar")
	add_child(spr)
	barra = ProgressBar.new()
	barra.min_value = 0
	barra.max_value = vida_max
	barra.value = vida
	barra.custom_minimum_size = Vector2(d.x, 10)
	barra.position = Vector2(-d.x / 2.0, -d.y - 18)
	barra.visible = false
	barra.show_percentage = false
	add_child(barra)

func activar() -> void:
	activo = true
	barra.visible = true

func _physics_process(delta: float) -> void:
	if muerto or not activo:
		return
	t += delta
	var jug = get_tree().get_first_node_in_group("jugador")
	global_position.x = centro.x + sin(t * 0.7) * 90.0
	global_position.y = centro.y + sin(t * 1.7) * 18.0
	if jug:
		spr.flip_h = jug.global_position.x > global_position.x
	t_disparo += delta
	var intervalo := 1.6 if mundo < 3 else 1.1
	if t_disparo >= intervalo:
		t_disparo = 0.0
		_disparar()

func _disparar() -> void:
	var jug = get_tree().get_first_node_in_group("jugador")
	if jug == null:
		return
	Util.play(self, "res://audio/fire.wav", -8.0)
	var escena_fb = preload("res://scripts/fireball.gd")
	for i in (2 if mundo < 3 else 3):
		var fb = Node2D.new()
		fb.set_script(escena_fb)
		fb.global_position = global_position + Vector2(0, -40)
		var dirv: Vector2 = (jug.global_position + Vector2(0, -14) - fb.global_position).normalized()
		fb.velocidad = dirv * (95.0 + i * 18.0)
		get_parent().add_child(fb)
		fb.global_position = global_position + Vector2(0, -40) + Vector2(i * 6, i * -4)

func recibir_golpe() -> void:
	if muerto or not activo:
		return
	vida -= 1
	barra.value = vida
	Util.play(self, "res://audio/hit.wav", -4.0)
	spr.modulate = Color(3, 3, 3)
	var tw := create_tween()
	tw.tween_property(spr, "modulate", Color.WHITE, 0.15)
	if vida <= 0:
		muerto = true
		Util.play(self, "res://audio/victory.wav", -4.0)
		var tween := create_tween()
		spr.modulate = Color(5, 5, 5)
		tween.tween_property(spr, "modulate:a", 0.0, 0.5)
		tween.tween_callback(func():
			emit_signal("derrotado")
			queue_free())
