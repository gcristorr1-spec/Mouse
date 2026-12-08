extends Node3D
## SONDA DESIERTO (v1.2) — reproducción del «se pega / se bugea» de Darrin
## en el mundo 5 (Desierto Cálido). Dos partes:
## A) SOLAPE: consulta física de la cápsula del jugador en la llegada por
##    la puerta del hub y en el spawn del mundo (margen 0: se clasifica
##    el contacto normal con el suelo).
## B) EMPUJES: para cada colisionador del mundo (la Mesa por capas y
##    esquinas, los 9 cactus, la choza girada −0,3, las 3 palmeras, los
##    3 TRONCOS CAÍDOS — sospechosos principales —, rocas, secos, farol,
##    postes de la puerta, borde/duna y el cruce del oasis) se empuja de
##    frente con la palanca (ruta real de entrada del jugador) y luego se
##    exige ESCAPE libre. Se cuenta cuántas veces actúa la red
##    anti-atascos (jugador.desatascos) y la altura máxima alcanzada.
## FALLO = escape < 0,5 m, paso libre < 60 %, o red desbocada (>3
## actuaciones en un solo empuje de frente).

var _juego: Node
var _jug: Node
var _casos: Array = []
var _i := -1
var _paso := -1
var _t := 0
var _pos_paso := Vector3.ZERO
var _desatascos0 := 0
var _max_y := 0.0
var _fallos := 0
var _resultados: Array = []

const M5 := 5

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
	# las puertas no deben teletransportar durante la sonda
	for wid in _juego._puertas.keys():
		for p in _juego._puertas[wid]:
			(p as Area3D).set_deferred("monitoring", false)
	_jug = _juego._jugador
	_definir()

# Un paso: [dir Vector2, frames, tipo]  tipo: "contacto" | "escape" | "libre" | "rasante"
func _caso(nombre: String, inicio: Vector3, pasos: Array) -> void:
	_casos.append({"nombre": nombre, "inicio": inicio, "pasos": pasos})

func _definir() -> void:
	var C := func(d: Vector2, f: int) -> Array: return [d, f, "contacto"]
	var E := func(d: Vector2, f: int) -> Array: return [d, f, "escape"]
	var L := func(d: Vector2, f: int) -> Array: return [d, f, "libre"]
	var P := func(d: Vector2, f: int) -> Array: return [d, f, "contacto"]
	# --- llegada y spawn: salida libre en las 4 direcciones
	var llegada := Vector3(3.41, 0, 11.78)
	for d in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]:
		_caso("llegada dir %s" % d, llegada, [L.call(d, 30)])
	_caso("spawn libre N", Vector3(0, 0, 12), [L.call(Vector2(0, -1), 40)])
	# --- LA MESA (11,-9): capas 7×5 / 5,4×3,8 / 3,6×2,6 apiladas
	_caso("mesa cara sur", Vector3(11, 0, -4.6),
		[C.call(Vector2(0, -1), 50), E.call(Vector2(-1, 0), 30), E.call(Vector2(1, 0), 30)])
	_caso("mesa cara norte", Vector3(11, 0, -13.4),
		[C.call(Vector2(0, 1), 50), E.call(Vector2(0, -1), 30)])
	_caso("mesa esquina SE", Vector3(15.6, 0, -5.4),
		[C.call(Vector2(-0.707, -0.707), 50), E.call(Vector2(0, 1), 30), E.call(Vector2(1, 0), 30)])
	_caso("mesa rasante sur", Vector3(6.6, 0, -5.7),
		[[Vector2(0.94, -0.34), 110, "rasante"]])
	# --- 9 cactus: frente desde el sur y escape
	var cactus := [Vector3(-18, 0, -12), Vector3(-5, 0, -13), Vector3(18.5, 0, -2),
		Vector3(-19, 0, 4), Vector3(16, 0, 9), Vector3(-6, 0, 5), Vector3(2, 0, -6),
		Vector3(-16, 0, 12), Vector3(19, 0, -13)]
	for i in cactus.size():
		var p: Vector3 = cactus[i]
		_caso("cactus %d %s" % [i + 1, p], p + Vector3(0, 0, 1.3),
			[C.call(Vector2(0, -1), 40), E.call(Vector2(0, 1), 25)])
	# --- choza girada −0,3 en (6,0,2): caras en su marco local
	var base := Transform3D(Basis(Vector3.UP, -0.3), Vector3(6, 0, 2))
	var caras := [
		[Vector3(0, 0, 3.4), Vector3(0, 0, -1)],
		[Vector3(0, 0, -3.4), Vector3(0, 0, 1)],
		[Vector3(3.9, 0, 0), Vector3(-1, 0, 0)],
		[Vector3(-3.9, 0, 0), Vector3(1, 0, 0)],
	]
	for j in caras.size():
		var ini: Vector3 = base * (caras[j][0] as Vector3)
		var empuje: Vector3 = (base.basis * (caras[j][1] as Vector3))
		var dir := Vector2(empuje.x, empuje.z).normalized()
		_caso("choza cara %d" % j, ini, [C.call(dir, 40), E.call(-dir, 25)])
	var ini_r: Vector3 = base * Vector3(-3.6, 0, 2.95)
	var dir_r3: Vector3 = base.basis * Vector3(1, 0, 0)
	_caso("choza rasante sur", ini_r, [[Vector2(dir_r3.x, dir_r3.z).normalized(), 100, "rasante"]])
	# --- 3 palmeras del oasis
	for p in [Vector3(-14.6, 0, -3.9), Vector3(-7.5, 0, -4.1), Vector3(-13.9, 0, -9.4)]:
		_caso("palmera %s" % p, p + Vector3(0.25, 0, 1.25),
			[C.call(Vector2(0, -1), 40), E.call(Vector2(0, 1), 25)])
	# --- LOS TRONCOS CAÍDOS (sospechosos principales)
	# t1: eje X en (−3.5, −9.5), r 0,18, largo 2,4
	_caso("tronco1 sur", Vector3(-3.5, 0, -8.2),
		[C.call(Vector2(0, -1), 50), E.call(Vector2(0, 1), 25)])
	_caso("tronco1 norte", Vector3(-3.5, 0, -10.8),
		[C.call(Vector2(0, 1), 50), E.call(Vector2(0, -1), 25)])
	_caso("tronco1 paralelo", Vector3(-5.8, 0, -9.02),
		[[Vector2(1, 0), 70, "libre_blando"]])
	_caso("tronco1 diagonal valle", Vector3(-3.5, 0, -8.15),
		[C.call(Vector2(0.33, -0.94), 55), E.call(Vector2(0, 1), 25)])
	_caso("tronco1 extremo O", Vector3(-5.85, 0, -9.5),
		[C.call(Vector2(1, 0), 50), E.call(Vector2(-1, 0), 25)])
	_caso("tronco1 sobre el tronco", Vector3(-3.5, 0.75, -9.5),
		[[Vector2(0, -1), 45, "libre_blando"]])
	# t2: eje Z en (15.5, 13.5), r 0,15, largo 1,9
	_caso("tronco2 oeste", Vector3(14.2, 0, 13.5),
		[C.call(Vector2(1, 0), 50), E.call(Vector2(-1, 0), 25)])
	_caso("tronco2 extremo S", Vector3(15.5, 0, 11.2),
		[C.call(Vector2(0, 1), 50), E.call(Vector2(0, -1), 25)])
	# t3: eje ≈(−0.82, 0.57) en (−17.5, 7.5), r 0,16, largo 2,1
	var eje3 := Vector2(-0.82, 0.57).normalized()
	var perp3 := Vector2(0.57, 0.82).normalized()
	var cen3 := Vector3(-17.5, 0, 7.5)
	_caso("tronco3 perpendicular", cen3 + Vector3(perp3.x, 0, perp3.y) * 1.35,
		[C.call(-perp3, 50), E.call(perp3, 25)])
	var ext3: Vector3 = cen3 + Vector3(eje3.x, 0, eje3.y) * 1.05
	_caso("tronco3 extremo", ext3 + Vector3(eje3.x, 0, eje3.y) * 1.3,
		[C.call(-eje3, 50), E.call(eje3, 25)])
	# --- rocas y secos
	var rocas := [Vector3(-19.5, 0, -14.5), Vector3(0, 0, -14.5), Vector3(19.5, 0, 12),
		Vector3(-8, 0, -0.5), Vector3(14, 0, -14), Vector3(-20, 0, 9)]
	for i in rocas.size():
		var p: Vector3 = rocas[i]
		_caso("roca %d" % (i + 1), p + Vector3(0, 0, 1.4),
			[C.call(Vector2(0, -1), 40), E.call(Vector2(0, 1), 25)])
	for p in [Vector3(-18, 0, -6), Vector3(4, 0, -12), Vector3(18, 0, 5), Vector3(-14, 0, -13.5)]:
		_caso("seco %s" % p, p + Vector3(0, 0, 1.3),
			[C.call(Vector2(0, -1), 40), E.call(Vector2(0, 1), 25)])
	# --- farol del oasis, postes de la puerta, borde con duna, cruce del oasis
	_caso("farol", Vector3(-11, 0, -6.6),
		[C.call(Vector2(0, -1), 40), E.call(Vector2(0, 1), 25)])
	_caso("poste puerta O", Vector3(1.5, 0, 13.8),
		[C.call(Vector2(1, 0), 45), E.call(Vector2(-1, 0), 25)])
	_caso("borde duna O", Vector3(-18.5, 0, -12),
		[C.call(Vector2(-1, 0), 50), E.call(Vector2(1, 0), 30)])
	_caso("cruce oasis", Vector3(-12.5, 0, -0.5), [L.call(Vector2(0, -1), 100)])
	# v1.2: la duna norte ahora tiene colisión — se sube a la arena o se
	# frena en su pie, pero Ñiomo NO se hunde en ella (max_y lo cuenta)
	_caso("duna norte", Vector3(-1, 0, -10.0),
		[P.call(Vector2(0, -1), 70), E.call(Vector2(0, 1), 30)])

func _solape() -> void:
	var space := get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.0
	var puntos := {"llegada hub": Vector3(3.41, 0, 11.78), "spawn": Vector3(0, 0, 12),
		"junto al farol": Vector3(-11, 0, -7.1)}
	for nombre in puntos.keys():
		var centro: Vector3 = _juego.origen(M5) + (puntos[nombre] as Vector3) + Vector3(0, 0.5, 0)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		q.transform = Transform3D(Basis(), centro)
		q.collision_mask = 1
		q.margin = 0.0
		var hits := space.intersect_shape(q, 16)
		var malos := 0
		var detalle := ""
		for h in hits:
			var col = h["collider"]
			var cs := (col as CollisionObject3D).get_child(0) as CollisionShape3D
			var es_suelo := false
			if cs != null and cs.shape is BoxShape3D:
				var sz := (cs.shape as BoxShape3D).size
				es_suelo = sz.x >= 40.0 and sz.y <= 1.01
			if es_suelo:
				detalle += " [suelo: contacto normal]"
			else:
				malos += 1
				detalle += " [" + ((col as Node).get_path() as String).trim_prefix("/root/") + "]"
		if malos > 0:
			_fallos += 1
		print("DESIERTO SOLAPE ", nombre, ": ", "LIBRE" if malos == 0 else "SOLAPA x%d" % malos, detalle)

func _siguiente() -> void:
	_i += 1
	if _i >= _casos.size():
		print("SONDA_DESIERTO FIN fallos=", _fallos)
		get_tree().quit(1 if _fallos > 0 else 0)
		return
	var c: Dictionary = _casos[_i]
	_juego.fijar_mundo(M5, c["inicio"])
	_paso = -1
	_t = 0
	_desatascos0 = _jug.desatascos
	_max_y = 0.0
	_resultados.clear()

func _physics_process(_delta: float) -> void:
	if _i < 0:
		_siguiente()
		return
	_t += 1
	_max_y = maxf(_max_y, _jug.global_position.y - _juego.origen(M5).y)
	var c: Dictionary = _casos[_i]
	var pasos: Array = c["pasos"]
	if _paso < 0:
		_jug.entrada = Vector2.ZERO
		if _t >= 14:
			if _i == 0:
				_solape()
			_paso = 0
			_t = 0
			_pos_paso = _jug.global_position
		return
	var p: Array = pasos[_paso]
	_jug.entrada = p[0]
	if _t >= int(p[1]):
		var disp := Vector2(_jug.global_position.x - _pos_paso.x,
			_jug.global_position.z - _pos_paso.z)
		var dir: Vector2 = p[0]
		var avance := disp.dot(dir.normalized()) if dir.length() > 0.01 else disp.length()
		var redes: int = _jug.desatascos - _desatascos0
		_resultados.append([p[2], avance, redes, int(p[1])])
		_desatascos0 = _jug.desatascos
		_paso += 1
		_t = 0
		_pos_paso = _jug.global_position
		if _paso >= pasos.size():
			_jug.entrada = Vector2.ZERO
			_evaluar(c)
			_siguiente()

func _evaluar(c: Dictionary) -> void:
	var nombre: String = c["nombre"]
	var malo := ""
	for r in _resultados:
		var tipo: String = r[0]
		var avance: float = r[1]
		var redes: int = r[2]
		var frames: int = r[3]
		var esperado := 3.6 * (float(frames) / 60.0)
		match tipo:
			"escape":
				if avance < 0.5:
					malo += " escape=%.2f" % avance
			"libre":
				if avance < esperado * 0.6:
					malo += " libre=%.2f/%.2f" % [avance, esperado]
			"libre_blando":
				if avance < 1.2:
					malo += " avance=%.2f" % avance
			"rasante":
				if avance < esperado * 0.55:
					malo += " rasante=%.2f/%.2f" % [avance, esperado]
			"contacto":
				if redes > 3:
					malo += " red_desbocada=%d" % redes
	if malo != "":
		_fallos += 1
	var linea := "DESIERTO %s %s pasos=" % ["PEGADO" if malo != "" else "OK    ", nombre]
	for r in _resultados:
		linea += "[%s av=%.2f red=%d] " % [r[0], r[1], r[2]]
	linea += "max_y=%.2f" % _max_y
	if malo != "":
		linea += " FALLO:" + malo
	print(linea)
