extends Node3D
## SONDA DE ATASCOS 2 (diagnóstico v1.1) — escenarios de juego real:
## A) LLEGADAS por puerta: se coloca a Ñiomo EXACTAMENTE donde lo deja el
##    teletransporte de _cambiar_mundo en cada puerta de cada mundo y debe
##    poder salir en las 4 direcciones (si alguna llegada cae dentro de un
##    colisionador, aquí se ve).
## B) RAJAS del arroyo: las rendijas entre el extremo del muro de orilla y el
##    costado del puente (x≈-4,65 y x≈-1,35): empuje al sur y salidas.
## C) DESLIZAMIENTO: empuje rasante (80 % a lo largo, 35 % contra) sobre
##    muros largos: debe avanzar ≥55 % de lo esperado.
## D) TROL: empuje contra el cuerpo del trol y salida.

var _juego: Node
var _jug: Node
var _casos: Array = []
var _i := -1
var _fase := 0
var _t := 0
var _pos0 := Vector3.ZERO
var _fallos := 0
var _dir_idx := 0
var _dirs := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]

func _ready() -> void:
	_juego = load("res://escenas/juego.tscn").instantiate()
	_juego.captura_modo = true
	add_child(_juego)
	for h in _juego.get_children():
		if h is CanvasLayer and (h as CanvasLayer).layer == 2:
			h.visible = false
	_juego._we.environment.glow_enabled = false
	_juego._sol.shadow_enabled = false
	for id in _juego._climas.keys():
		(_juego._climas[id] as Node3D).visible = false
	_juego._luciernagas_hub.visible = false
	_jug = _juego._jugador
	_definir()

func _definir() -> void:
	# A) llegadas: replicar la fórmula de _cambiar_mundo
	for wid in range(1, 11):
		for p_def in _juego._defs[wid]["puertas"]:
			var lp: Vector3 = p_def["pos"]
			var hc := Vector3(-lp.x, 0, -lp.z)
			if hc.length() < 0.5:
				var ry: float = p_def.get("ry", 0.0)
				hc = Vector3(sin(ry), 0, cos(ry))
			else:
				hc = hc.normalized()
			var llegada: Vector3 = lp + hc * 2.1 + Vector3(0, 0.1, 0)
			_casos.append(["llegada", wid, llegada, p_def["tag"]])
	# B) rajas del arroyo (hub)
	_casos.append(["raja", 1, Vector3(-4.65, 0, 4.6), "oeste"])
	_casos.append(["raja", 1, Vector3(-1.35, 0, 4.6), "este"])
	# C) deslizamientos rasantes
	_casos.append(["desliza", 1, Vector3(-12.0, 0, -5.6), Vector2(0.94, -0.34), "muro plaza →E"])
	_casos.append(["desliza", 1, Vector3(-12.0, 0, -7.3), Vector2(0.94, 0.34), "casa hub →E"])
	_casos.append(["desliza", 1, Vector3(12.0, 0, 0.2), Vector2(-0.94, 0.34), "orilla norte →W"])
	# D) trol (mundo 4): el trol queda quieto (activo=false en captura)
	_casos.append(["trol", 4, Vector3(2.0, 0, -3.4), "cuerpo del trol"])

func _siguiente() -> void:
	_i += 1
	if _i >= _casos.size():
		print("SONDA2 FIN fallos=", _fallos)
		get_tree().quit(1 if _fallos > 0 else 0)
		return
	var c: Array = _casos[_i]
	_juego.fijar_mundo(int(c[1]), c[2])
	_fase = 0
	_t = 0
	_dir_idx = 0

func _physics_process(_delta: float) -> void:
	if _i < 0:
		_siguiente()
		return
	_t += 1
	var c: Array = _casos[_i]
	match String(c[0]):
		"llegada", "raja", "trol":
			match _fase:
				0:
					_jug.entrada = Vector2.ZERO
					if _t >= 12:
						_pos0 = _jug.global_position
						_fase = 1
						_t = 0
				1:
					# raja: primero empuje al sur (a la rendija); llegada/trol: directo a direcciones
					if String(c[0]) == "raja":
						_jug.entrada = Vector2(0, 1)
						if _t >= 40:
							_fase = 2
							_t = 0
							_dir_idx = 0
							_pos0 = _jug.global_position
					else:
						_fase = 2
						_t = 0
						_dir_idx = 0
						_pos0 = _jug.global_position
				2:
					_jug.entrada = _dirs[_dir_idx]
					if _t >= 30:
						var d := Vector2(_jug.global_position.x - _pos0.x, _jug.global_position.z - _pos0.z).length()
						var nombre := "llegada m%02d/%s" % [int(c[1]), c[3]] if String(c[0]) == "llegada" else String(c[0]) + " " + String(c[3])
						if d < 0.35:
							_fallos += 1
							print("SONDA2 PEGADO ", nombre, " dir=", _dirs[_dir_idx], " avance=", snappedf(d, 0.01), " pos=", _jug.global_position)
						_dir_idx += 1
						_t = 0
						_pos0 = _jug.global_position
						if _dir_idx >= 4:
							_jug.entrada = Vector2.ZERO
							_siguiente()
		"desliza":
			match _fase:
				0:
					_jug.entrada = Vector2.ZERO
					if _t >= 12:
						_pos0 = _jug.global_position
						_fase = 1
						_t = 0
				1:
					_jug.entrada = (c[3] as Vector2)
					if _t >= 110:
						var d := Vector2(_jug.global_position.x - _pos0.x, _jug.global_position.z - _pos0.z)
						var esperado := 3.6 * (110.0 / 60.0) * 0.94
						var avance := d.dot(Vector2(0.94, (c[3] as Vector2).y).normalized())
						var ok := avance >= esperado * 0.55
						if not ok:
							_fallos += 1
						print("SONDA2 ", "OK   " if ok else "LENTO", " desliza ", c[4], " avance=", snappedf(avance, 0.01), " esperado≈", snappedf(esperado, 0.01))
						_jug.entrada = Vector2.ZERO
						_siguiente()
