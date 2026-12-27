extends Node
## SONDA DIAGNÓSTICA (rescate FOBIA) — nombra el cuerpo fantasma en el
## punto de atasco (1.042, ~0, 10.157) del vagón 1:
##  1) consulta de forma (intersect_shape) con el cilindro del jugador y
##     MÁSCARA COMPLETA: todo cuerpo que solape, con posición y tamaño.
##  2) cast_motion en 4 direcciones desde el punto.
##  3) movimiento REAL por la ruta de la palanca (valor directo sobre la
##     palanca de la casa): traza de posición, contactos de deslizamiento
##     (nombre/ruta del cuerpo y normal) y velocidades cada 0,25 s.
## Escribe a /tmp/fobia-sonda.txt con flush por línea.

var juego: Node
var _f: FileAccess

const PIN := Vector3(1.042, 0.0, 10.157)

func _linea(t: String) -> void:
	print(t)
	if _f:
		_f.store_line(t)
		_f.flush()

func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _describir_cuerpo(c: Object) -> String:
	var partes: Array = []
	if c is Node:
		partes.append("ruta=%s" % (c as Node).get_path())
		partes.append("clase=%s" % (c as Node).get_class())
		if c is Node3D:
			partes.append("pos_global=%s" % str((c as Node3D).global_position))
		if c is CollisionObject3D:
			var co := c as CollisionObject3D
			partes.append("layer=%d mask=%d" % [co.collision_layer, co.collision_mask])
			for hijo in co.get_children():
				if hijo is CollisionShape3D:
					var cs := hijo as CollisionShape3D
					var sh := cs.shape
					var desc := sh.get_class()
					if sh is BoxShape3D:
						desc += " size=%s" % str((sh as BoxShape3D).size)
					elif sh is CylinderShape3D:
						desc += " r=%.3f h=%.3f" % [(sh as CylinderShape3D).radius, (sh as CylinderShape3D).height]
					elif sh is CapsuleShape3D:
						desc += " r=%.3f h=%.3f" % [(sh as CapsuleShape3D).radius, (sh as CapsuleShape3D).height]
					elif sh is SphereShape3D:
						desc += " r=%.3f" % (sh as SphereShape3D).radius
					partes.append("forma[%s @ %s]" % [desc, str(cs.global_position)])
	return " · ".join(partes)

func _ready() -> void:
	_f = FileAccess.open("/tmp/fobia-sonda.txt", FileAccess.WRITE)
	await _espera(0.5)
	var escena: PackedScene = load("res://escenas/juego.tscn")
	juego = escena.instantiate()
	add_child(juego)
	await _espera(1.0)
	var jug = juego.jugador
	# estado de juego directo (la sonda no prueba el flujo, solo física)
	juego.estado = "juego"
	jug.sentado = false
	jug.activo = true
	jug.rotation = Vector3(0, PI, 0)
	jug.pitch = 0.0
	# --- teletransporte al punto de atasco
	jug.global_position = PIN
	jug.velocity = Vector3.ZERO
	jug.reset_physics_interpolation()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_linea("== tras teletransporte: pos=%s en_suelo=%s en_pared=%s" % [
		str(jug.global_position), jug.is_on_floor(), jug.is_on_wall()])

	# --- 1) consulta de forma en el punto (máscara completa)
	var espacio: PhysicsDirectSpaceState3D = juego.get_world_3d().direct_space_state
	var cilindro := CylinderShape3D.new()
	cilindro.radius = 0.32
	cilindro.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cilindro
	q.transform = Transform3D(Basis(), PIN + Vector3(0, 0.85, 0))
	q.collision_mask = 0x7FFFFFFF
	q.collide_with_bodies = true
	q.collide_with_areas = true
	q.exclude = [jug.get_rid()]
	var golpes: Array = espacio.intersect_shape(q, 64)
	_linea("== intersect_shape en el punto: %d cuerpos/áreas" % golpes.size())
	for g in golpes:
		_linea("   SOLAPE: %s" % _describir_cuerpo(g["collider"]))
	# y con la máscara REAL del jugador (1|4)
	q.collision_mask = 1 | 4
	q.collide_with_areas = false
	var golpes2: Array = espacio.intersect_shape(q, 64)
	_linea("== intersect_shape con máscara del jugador (1|4): %d" % golpes2.size())
	for g in golpes2:
		_linea("   SOLAPE-MÁSCARA: %s" % _describir_cuerpo(g["collider"]))

	# --- 2) cast_motion en 4 direcciones (¿cuánto hay libre?)
	for dir in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		var qm := PhysicsShapeQueryParameters3D.new()
		qm.shape = cilindro
		qm.transform = Transform3D(Basis(), PIN + Vector3(0, 0.85, 0))
		qm.motion = dir * 1.0
		qm.collision_mask = 1 | 4
		qm.exclude = [jug.get_rid()]
		var frac: PackedFloat32Array = espacio.cast_motion(qm)
		_linea("== cast_motion %s → fracción libre %.3f" % [str(dir), frac[0] if frac.size() > 0 else -1.0])

	# --- 3) movimiento real: palanca a fondo hacia +Z (valor (0,-1))
	var palanca = juego.hud.palanca
	palanca._objetivo = Vector2(0, -1)
	_linea("== empujando +Z durante 3 s (traza cada 0,25 s)")
	var t := 0.0
	while t < 3.0:
		await _espera(0.25)
		t += 0.25
		var contactos: Array = []
		for i in jug.get_slide_collision_count():
			var col: KinematicCollision3D = jug.get_slide_collision(i)
			contactos.append("%s n=%s" % [(col.get_collider() as Node).name if col.get_collider() is Node else "?", str(col.get_normal())])
		_linea("   t=%.2f pos=%s vel=%s vel_real=%s suelo=%s pared=%s suelo_ang=%.1f contactos=%s" % [
			t, str(jug.global_position), str(jug.velocity), str(jug.get_real_velocity()),
			jug.is_on_floor(), jug.is_on_wall(),
			rad_to_deg(jug.get_floor_angle()) if jug.is_on_floor() else -1.0,
			str(contactos)])
	# --- 4) y ahora hacia -Z (volver), +X y -X, 1 s cada uno
	for par in [[Vector2(0, 1), "-Z"], [Vector2(1, 0), "+X"], [Vector2(-1, 0), "-X"]]:
		palanca._objetivo = par[0]
		await _espera(1.0)
		_linea("== tras 1 s hacia %s: pos=%s vel_real=%s contactos=%d" % [
			par[1], str(jug.global_position), str(jug.get_real_velocity()), jug.get_slide_collision_count()])
	palanca._objetivo = Vector2.ZERO

	# ============ CASOS DE ESQUINA (réplica sonda 11) ============
	# A) Como caminar_hasta: encarar un blanco lejano tras el banco y
	#    empujar con el valor calculado (adelante + corrección lateral).
	await _caso_caminar(Vector3(1.042, 0, 10.157), Vector3(0, 0, 2.3), "A cartel")
	# B) Diagonal pura contra la esquina (pared + frente del banco).
	jug.depurar = true
	await _caso_valor(Vector3(1.10, 0, 10.05), PI, Vector2(-0.707, 0.707), "B diagonal esquina")
	jug.depurar = false
	# C) De frente (-Z) contra el frente del banco, con deriva leve.
	jug.depurar = true
	await _caso_valor(Vector3(0.85, 0, 10.30), 0.0, Vector2(0.12, -1), "C frente banco")
	jug.depurar = false
	# D) Rozando el frente del banco hacia -X (ángulo cerrado, caso R15).
	await _caso_valor(Vector3(1.042, 0, 10.157), PI / 2.0, Vector2(0, -1), "D roce frente")
	# E) PRUEBAS DE GEMINI (consulta 2026-12-09): A/B sin asistido y la
	# prueba H2 (sin fuerza descendente ni floor snap en el punto).
	jug.asistido_activo = false
	await _caso_valor(Vector3(0.85, 0, 10.30), 0.0, Vector2(0.12, -1), "E1 C sin asistido")
	await _caso_valor(Vector3(1.10, 0, 10.05), PI, Vector2(-0.707, 0.707), "E2 B sin asistido")
	jug.depurar_sin_gravedad = true
	jug.floor_snap_length = 0.0
	await _caso_valor(Vector3(0.85, 0, 10.30), 0.0, Vector2(0.12, -1), "E3 C sin asistido, y=0, snap=0 (H2)")
	jug.depurar_sin_gravedad = false
	jug.floor_snap_length = 0.1
	jug.asistido_activo = true
	await _barrido()
	_linea("SONDA_FIN")
	get_tree().quit(0)

func _traza(jug, segundos: float, etiqueta: String) -> void:
	var t := 0.0
	var pos0: Vector3 = jug.global_position
	while t < segundos:
		await _espera(0.25)
		t += 0.25
		var contactos: Array = []
		for i in jug.get_slide_collision_count():
			var col: KinematicCollision3D = jug.get_slide_collision(i)
			contactos.append("%s n=%s prof=%.3f" % [
				(col.get_collider() as Node).name if col.get_collider() is Node else "?",
				str(col.get_normal()), col.get_depth()])
		_linea("   [%s] t=%.2f pos=%s vel_real=%s pared=%s contactos=%s" % [
			etiqueta, t, str(jug.global_position), str(jug.get_real_velocity()),
			jug.is_on_wall(), str(contactos)])
	_linea("   [%s] desplazamiento total: %.3f m" % [etiqueta, jug.global_position.distance_to(pos0)])

func _caso_valor(desde: Vector3, rot_y: float, valor: Vector2, etiqueta: String) -> void:
	var jug = juego.jugador
	jug.global_position = desde
	jug.velocity = Vector3.ZERO
	jug.rotation = Vector3(0, rot_y, 0)
	jug.reset_physics_interpolation()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_linea("== CASO %s: desde=%s rot_y=%.2f valor=%s" % [etiqueta, str(desde), rot_y, str(valor)])
	juego.hud.palanca._objetivo = valor
	await _traza(jug, 2.0, etiqueta)
	juego.hud.palanca._objetivo = Vector2.ZERO
	await _espera(0.2)

## BARRIDO LIBRE: desde los puntos feos de CADA vagón (bolsillos de
## esquina y frentes de banco, ambos lados) se camina estilo
## caminar_hasta hacia el pasillo central del vagón. Pasa si el cuerpo
## se desplaza > 1,0 m en 2 s (no clavado) en TODOS los puntos.
func _barrido() -> void:
	var jug = juego.jugador
	var fallos := 0
	var total := 0
	for v in range(6):
		var z0 := v * 13.2
		var puntos := [
			Vector3(1.05, 0, z0 + 10.16), Vector3(-1.05, 0, z0 + 10.16),
			Vector3(0.87, 0, z0 + 10.30), Vector3(-0.87, 0, z0 + 10.30),
			Vector3(1.05, 0, z0 + 3.36), Vector3(-1.05, 0, z0 + 6.76),
		]
		for p_v in puntos:
			var p: Vector3 = p_v
			total += 1
			# la sonda corre en estado «juego»: sin esto, las paradas del
			# tren sueltan ratas que convergen y BLOQUEAN con el cuerpo
			# (capa 4) los puntos del barrido — artefacto del arnés, no
			# atasco del juego (en partida la rata se mata a palos)
			juego.debug_postergar_eventos()
			for r in get_tree().get_nodes_in_group("rata"):
				r.queue_free()
			juego._ratas_vivas = 0
			juego._ratas_cola.clear()
			juego._parada_activa = false
			jug.global_position = p
			jug.velocity = Vector3.ZERO
			jug.reset_physics_interpolation()
			await get_tree().physics_frame
			await get_tree().physics_frame
			var destino := Vector3(0, 0, z0 + 6.0)
			var dir := destino - p
			jug.rotation = Vector3(0, atan2(-dir.x, -dir.z), 0)
			var adelante: Vector3 = -jug.global_transform.basis.z
			var derecha: Vector3 = jug.global_transform.basis.x
			adelante.y = 0.0
			derecha.y = 0.0
			var m: Vector3 = dir
			m.y = 0.0
			m = m.normalized()
			var valor := Vector2(m.dot(derecha.normalized()), -m.dot(adelante.normalized()))
			juego.hud.palanca._objetivo = valor
			var pos0: Vector3 = jug.global_position
			await _espera(2.0)
			juego.hud.palanca._objetivo = Vector2.ZERO
			var desp: float = jug.global_position.distance_to(pos0)
			if desp <= 1.0:
				fallos += 1
				_linea("   BARRIDO FALLO vagón %d desde %s: desp=%.3f pos=%s" % [v + 1, str(p), desp, str(jug.global_position)])
			await _espera(0.15)
	_linea("== BARRIDO: %d/%d puntos libres%s" % [total - fallos, total, " — BARRIDO_PASS" if fallos == 0 else " — BARRIDO_FAIL"])

func _caso_caminar(desde: Vector3, destino: Vector3, etiqueta: String) -> void:
	var jug = juego.jugador
	jug.global_position = desde
	jug.velocity = Vector3.ZERO
	jug.reset_physics_interpolation()
	await get_tree().physics_frame
	await get_tree().physics_frame
	# encarar el destino (como apuntar_hacia del autotest)
	var dir := destino - desde
	jug.rotation = Vector3(0, atan2(-dir.x, -dir.z), 0)
	var adelante: Vector3 = -jug.global_transform.basis.z
	var derecha: Vector3 = jug.global_transform.basis.x
	adelante.y = 0.0
	derecha.y = 0.0
	var m: Vector3 = dir
	m.y = 0.0
	m = m.normalized()
	var valor := Vector2(m.dot(derecha.normalized()), -m.dot(adelante.normalized()))
	_linea("== CASO %s: desde=%s destino=%s valor=%s rot_y=%.2f" % [etiqueta, str(desde), str(destino), str(valor), jug.rotation.y])
	juego.hud.palanca._objetivo = valor
	await _traza(jug, 3.0, etiqueta)
	juego.hud.palanca._objetivo = Vector2.ZERO
	await _espera(0.2)
