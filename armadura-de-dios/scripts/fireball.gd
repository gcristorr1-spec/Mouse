extends Node2D
class_name Fireball

var velocidad: Vector2 = Vector2.ZERO
var area: Area2D

func _ready() -> void:
	var spr := Sprite2D.new()
	spr.texture = Util.tex("res://sprites/fireball.png", 16, 16, Color(1, 0.5, 0.1))
	add_child(spr)
	area = Area2D.new()
	area.add_to_group("fireball")
	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 7.0
	col.shape = c
	area.add_child(col)
	add_child(area)
	area.body_entered.connect(_on_body)
	area.area_entered.connect(_on_area)

func _process(delta: float) -> void:
	global_position += velocidad * delta
	if velocidad.x < 0:
		scale.x = -1

func destruir() -> void:
	queue_free()

func _on_area(a: Area2D) -> void:
	pass

func _on_body(b: Node) -> void:
	if b.is_in_group("jugador"):
		if b.bloqueando:
			b.bloquear_proyectil()
			Util.play(self, "res://audio/hit.wav", -10.0)
			queue_free()
		else:
			b.recibir_dano(global_position)
			queue_free()
	elif b is StaticBody2D:
		queue_free()
