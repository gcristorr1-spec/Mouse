extends Node3D
## Arnés de capturas FINALES: arranca el juego de verdad (con splash del
## logo), fotografía el splash, el menú interactivo, los controles en
## pantalla ya jugando (toque real en JUGAR) y el mundo 4 con su HUD.
## Pensado para --fixed-fps 60: los tiempos del splash son los del juego.

var _juego: Node
var _f := 0
var _etapa := 0
var _espera := 0

const SALIDAS := {
	0: "splash", 1: "menu", 2: "controles", 3: "mundo-04"}

func _ready() -> void:
	_juego = load("res://escenas/juego.tscn").instantiate()
	add_child(_juego)

func _guardar(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var ruta := "/home/hatch/workspace/your_files/my-friend-niomo-%s.png" % nombre
	img.save_png(ruta)
	print("FINAL_OK ", ruta, " ", img.get_size())

func _buscar_boton(n: Node, texto: String) -> Button:
	if n is Button and (n as Button).text == texto:
		return n as Button
	for h in n.get_children():
		var r := _buscar_boton(h, texto)
		if r != null:
			return r
	return null

func _fisica(p: Vector2) -> Vector2:
	var vp := get_viewport().get_visible_rect().size
	return Vector2(p.x * vp.x / 1280.0, p.y * vp.y / 720.0)

func _tap(pos: Vector2) -> void:
	for presionado in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = _fisica(pos)
		e.pressed = presionado
		Input.parse_input_event(e)

func _physics_process(_delta: float) -> void:
	_f += 1
	match _etapa:
		0:  # intro: Ñiomo enorme tocando el cristal (~1,7 s de juego)
			if _f >= 100:
				_guardar(SALIDAS[0])
				_etapa = 1
		1:  # menú ya revelado tras la intro (~6,9 s)
			if _f >= 440:
				_guardar(SALIDAS[1])
				var b := _buscar_boton(_juego._hud, "JUGAR")
				if b:
					_tap(b.get_global_rect().get_center())
				_etapa = 2
				_espera = _f + 40
		2:  # jugando: controles en pantalla en el hub
			if _f >= _espera:
				_guardar(SALIDAS[2])
				_juego.fijar_mundo(4, Vector3(0.0, 0.1, 4.0))
				_etapa = 3
				_espera = _f + 45
		3:  # mundo 4 con HUD (y el trol patrullando)
			if _f >= _espera:
				_guardar(SALIDAS[3])
				_etapa = 4
				_espera = _f + 10
		4:
			if _f >= _espera:
				get_tree().quit()
