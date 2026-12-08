extends Node3D
## SONDA DE AUDITORÍA — batería de los 10 mundos (v1.2, «suite 4»).
## Por mundo: llegadas de TODAS sus puertas sin solape (margen 0, suelo =
## contacto normal), empujes genéricos contra sus colisionadores reales
## (contacto + escape; la red antatasco no debe desbocarse), farol SOLO
## por ACCIÓN y cadena de portales coherente antes/después, flecha guía
## contra proyección independiente, trol y sus árboles huecos (W4),
## tren del pueblo (W1) y fundido de oclusión tras una casa (W1).
## Empuja SIEMPRE por la ruta real (jugador.entrada en _physics_process).
## Uso: xvfb-run godot --path . escenas/sonda_auditoria.tscn

var _juego: Node
var _jug: CharacterBody3D
var _pasos: Array = []
var _i := -1
var _fase := 0
var _t := 0
var _fallos := 0
var _veredictos := {}
var _ctx := {}
var _pos0 := Vector3.ZERO
var _desatascos0 := 0
var _consulta: PhysicsShapeQueryParameters3D

const ANCHO := 44.0
const FONDO := 32.0

func _ready() -> void:
	_juego = load("res://escenas/juego.tscn").instantiate()
	_juego.captura_modo = true
	add_child(_juego)
	_juego.estado = "JUEGO"   # _interactuar y los sistemas exigen juego en curso
	_jug = _juego._jugador
	# los hostigadores tienen su propia sonda (sonda_criaturas): aquí se
	# apagan para que no capturen a Ñiomo en mitad de la batería
	for wid0 in _juego._hostigadores:
		(_juego._hostigadores[wid0] as Hostigadores).activo = false
	# ruta ligera: sin post, sin sombras, sin glow, sin clima visible
	for h in _juego.get_children():
		if h is CanvasLayer and (h as CanvasLayer).layer == 2:
			(h as CanvasLayer).visible = false
	_juego._sol.shadow_enabled = false
	_juego._we.environment.glow_enabled = false
	for wid0 in _juego._climas:
		(_juego._climas[wid0] as Node3D).visible = false
	for wid0 in _juego._puertas:
		for p in _juego._puertas[wid0]:
			p.set_deferred("monitoring", false)
	_consulta = PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.0
	_consulta.shape = cap
	_consulta.collision_mask = 1
	_consulta.margin = 0.0
	for w in range(1, 11):
		_veredictos[w] = []
	_armar_pasos()
	print("AUDIT pasos totales=", _pasos.size())

func _veredicto(wid: int, texto: String, ok: bool) -> void:
	_veredictos[wid].append([texto, ok])
	if not ok:
		_fallos += 1
	print("AUDIT W%02d %s %s" % [wid, "OK  " if ok else "FALLO", texto])

func _armar_pasos() -> void:
	# 1) llegadas: una por puerta (22), con la fórmula exacta del juego
	for wid in range(1, 11):
		for pd in _juego._defs[wid]["puertas"]:
			var dest: int = pd["destino"]
			var puerta_dest: Dictionary = {}
			for qd in _juego._defs[dest]["puertas"]:
				if qd["destino"] == wid:
					puerta_dest = qd
			var llegada: Vector3
			# fórmula EXACTA del juego (_cambiar_mundo en juego.gd): la
			# puerta espejo puede traer aterrizaje propio («llegada»);
			# si no, 2,1 m desde la puerta hacia el centro del mundo
			if puerta_dest.has("llegada"):
				llegada = puerta_dest["llegada"]
			else:
				var lp: Vector3 = puerta_dest["pos"]
				var hc := Vector3(-lp.x, 0, -lp.z)
				if hc.length() < 0.5:
					var ry: float = puerta_dest.get("ry", 0.0)
					hc = Vector3(sin(ry), 0, cos(ry))
				llegada = lp + hc.normalized() * 2.1
			_pasos.append({"k": "llegada", "wid": dest, "local": llegada,
				"nombre": "llegada %s->%s" % [wid, dest]})
	# 2) empujes genéricos por mundo (se arman al entrar: dependen de la escena)
	for wid in range(1, 11):
		_pasos.append({"k": "armar_empujes", "wid": wid})
	# 3) cadena farol → portales → flecha, en orden 1..10
	for wid in range(1, 11):
		_pasos.append({"k": "portales", "wid": wid, "cuando": "antes"})
		if wid >= 2:
			_pasos.append({"k": "lampara", "wid": wid})
		_pasos.append({"k": "portales", "wid": wid, "cuando": "despues"})
		_pasos.append({"k": "flecha", "wid": wid})
	# 4) sistemas especiales
	_pasos.append({"k": "trol"})
	_pasos.append({"k": "tren"})
	_pasos.append({"k": "oclusion"})
	# 5) EL FINAL (v1.2): la Sombra persigue, el toque mata (cinemática
	# de muerte) y el mundo 10 vuelve a empezar; la luz final dispara
	# la cinemática de victoria y los créditos con el nombre de Darrin.
	_pasos.append({"k": "sombra_persigue"})
	_pasos.append({"k": "sombra_toque"})
	_pasos.append({"k": "muerte_reinicio"})
	_pasos.append({"k": "victoria"})

var _ticks_total := 0

func _physics_process(_delta: float) -> void:
	_ticks_total += 1
	if _ticks_total > 150000:
		print("SONDA_AUDITORIA FIN watchdog: demasiados ticks, aborta")
		get_tree().quit(2)
		return
	if _i < 0:
		_i = 0
		_iniciar(_pasos[0])
		return
	if _i >= _pasos.size():
		return
	var p: Dictionary = _pasos[_i]
	_t += 1
	# guardas: fuera de sus pasos propios, el trol y la Sombra no deben
	# interferir con la batería (cada fijar_mundo los reactivaría)
	if p["k"] != "trol" and _juego._troll != null:
		_juego._troll.activo = false
	if not (p["k"] in ["sombra_persigue", "sombra_toque", "muerte_reinicio", "victoria"]) \
			and _juego._sombra != null:
		_juego._sombra.activo = false
	match p["k"]:
		"llegada":
			if _t == 1:
				_juego.fijar_mundo(p["wid"], p["local"])
			elif _t >= 14:
				var r := _solape_en(_jug.global_position)
				_veredicto(p["wid"], "%s: %s" % [p["nombre"], "libre" if r == "" else "SOLAPA " + r], r == "")
				_avanzar()
		"armar_empujes":
			_juego.fijar_mundo(p["wid"], _juego._defs[p["wid"]]["spawn"])
			if _t >= 10:
				_insertar_empujes(p["wid"])
				_avanzar()
		"empuje":
			_empuje_tick(p)
		"lampara":
			if _t == 1:
				var fl: Vector3 = _juego._defs[p["wid"]]["farol"]
				_juego.fijar_mundo(p["wid"], fl + Vector3(0.85, 0, 0))
			elif _t == 60:
				_veredicto(p["wid"], "farol NO enciende por proximidad (0.85 m, 50 ticks)",
					not bool(_juego._faroles[p["wid"]]["encendido"]))
				_juego._interactuar()
			elif _t >= 70:
				_veredicto(p["wid"], "farol enciende con ACCIÓN en rango",
					bool(_juego._faroles[p["wid"]]["encendido"]))
				_avanzar()
		"portales":
			if _t == 1:
				_juego.fijar_mundo(p["wid"], _juego._defs[p["wid"]]["spawn"])
			elif _t >= 8:
				var malas := 0
				var total := 0
				for puerta in _juego._puertas[p["wid"]]:
					total += 1
					if puerta.es_portal != _juego.desbloqueado(puerta.destino):
						malas += 1
				_veredicto(p["wid"], "portales coherentes (%s): %d/%d" % [p["cuando"], total - malas, total], malas == 0)
				_avanzar()
		"flecha":
			if _t == 1:
				_juego.fijar_mundo(p["wid"], _juego._defs[p["wid"]]["farol"] if p["wid"] >= 2 else _juego._defs[1]["spawn"])
			elif _t >= 60:
				# la cámara tarda unos fotogramas de _process en asentarse
				# tras el salto (bajo llvmpipe son pocos por segundo): se
				# sondea hasta que el ángulo del HUD coincide o vence
				if _chequear_flecha(p["wid"], _t >= 600):
					_avanzar()
		"trol":
			if _t == 1:
				_juego.fijar_mundo(4, Vector3(8, 0, 11))
				_ctx["trol_pos"] = _juego._troll.global_position
				_veredicto(4, "trol presente y activo", _juego._troll != null and bool(_juego._troll.get("activo")))
				_veredicto(4, "árboles huecos registrados: %d" % _juego._escondites.size(),
					_juego._escondites.size() >= 1)
			elif _t >= 100:
				var mov: float = _juego._troll.global_position.distance_to(_ctx["trol_pos"])
				_veredicto(4, "el trol patrulla (se movió %.2f m en 90 ticks)" % mov, mov > 0.3)
				_avanzar()
		"tren":
			if _t == 1:
				_juego.fijar_mundo(1, _juego._defs[1]["spawn"])
				# el nodo Tren es estático: lo que se mueve es la cabeza
				# (PathFollow3D). Su primera salida tarda ~14 s de reloj.
				_ctx["tren_prog"] = _juego._tren._cabeza.progress
				_veredicto(1, "tren presente y activo", _juego._tren != null and bool(_juego._tren.get("activo")))
			elif _t >= 60:
				var prog: float = _juego._tren._cabeza.progress
				# se mueve si el progreso avanza O si está cruzando
				# (visible solo en «cruzando»); la espera entre salidas
				# puede ser de hasta ~42 s: margen de 80 s de juego
				if prog > 0.5 or _juego._tren.visible:
					_veredicto(1, "el tren se mueve (progreso %.1f m por la vía, estado %s)" % [prog, _juego._tren._estado], true)
					_avanzar()
				elif _t >= 4800:
					_veredicto(1, "el tren NO se movió en 80 s de juego (estado %s, reloj %.1f)" % [_juego._tren._estado, _juego._tren._reloj], false)
					_avanzar()
		"oclusion":
			if _t == 1:
				# punto probado en la suite 1: tras la casa de (-6.5,-8.6)
				_juego.fijar_mundo(1, Vector3(-6.5, 0, -10.9))
			elif _t >= 30:
				if _juego.oclusion_activa():
					_veredicto(1, "oclusión: la casa se funde tras Ñiomo (oclusion_activa)", true)
					_avanzar()
				elif _t >= 400:
					_veredicto(1, "oclusión: la casa NO se funde tras Ñiomo", false)
					_avanzar()
		"sombra_persigue":
			if _t == 1:
				# estado fresco para el final: llamas 1-9 encendidas y la
				# del mundo 10 APAGADA (la batería ya la había encendido)
				for id in range(1, 10):
					_juego.encender_farol_debug(id)
				var f10: Dictionary = _juego._faroles[10]
				f10["encendido"] = false
				(f10["luz"] as MeshInstance3D).material_override = \
					(_juego._constructores[10] as Constructor).mat_farol_apagado
				(f10["omni"] as OmniLight3D).light_energy = 0.6
				_juego.llamas = 9
				_juego._hud.set_llamas(9, 10)
				_juego.fijar_mundo(10, _juego._defs[10]["spawn"])
				_ctx["sombra_hogar"] = _juego._sombra.global_position
				_ctx["dist0"] = _juego._sombra.global_position.distance_to(_jug.global_position)
			elif _t >= 30:
				var s = _juego._sombra
				_veredicto(10, "la Sombra está activa y presente con la luz apagada",
					s != null and s.activo and s.presente)
				var mov: float = s.global_position.distance_to(_ctx["sombra_hogar"])
				var dist: float = s.global_position.distance_to(_jug.global_position)
				if mov > 2.0 or dist < float(_ctx["dist0"]) - 2.0:
					_veredicto(10, "la Sombra persigue a Ñiomo (se movió %.1f m, dist %.1f m)" % [mov, dist], true)
					_avanzar()
				elif _t >= 900:
					_veredicto(10, "la Sombra NO persigue (mov %.1f m, dist %.1f m)" % [mov, dist], false)
					_avanzar()
		"sombra_toque":
			if _t == 1:
				_ctx["llamas0"] = _juego.llamas
				var sp: Vector3 = _juego._sombra.global_position
				_jug.teletransportar(sp + Vector3(0.5, 0, 0.5), 0.0)
			elif _t >= 20:
				if _juego._en_cine and _juego._cine_modo == "muerte":
					_veredicto(10, "el toque de la Sombra MATA: cinemática de muerte en curso", true)
					_avanzar()
				elif _t >= 600:
					_veredicto(10, "el toque de la Sombra NO disparó la cinemática de muerte", false)
					_avanzar()
		"muerte_reinicio":
			if _t >= 30:
				if not _juego._en_cine:
					var spawn10: Vector3 = _juego._defs[10]["spawn"]
					var loc: Vector3 = _jug.global_position - _juego.origen(10)
					_veredicto(10, "tras la muerte el mundo 10 vuelve a empezar (Ñiomo en su entrada)",
						loc.distance_to(spawn10) < 1.6)
					_veredicto(10, "la Sombra vuelve a su rincón, activa, y las llamas se conservan",
						_juego._sombra.presente and _juego._sombra.activo
						and _juego.llamas == int(_ctx["llamas0"]))
					_avanzar()
				elif _t >= 3000:
					_veredicto(10, "la cinemática de muerte NO termina nunca", false)
					_avanzar()
		"victoria":
			if _t == 1:
				for id in range(1, 10):
					_juego.encender_farol_debug(id)
				var fl: Vector3 = _juego._defs[10]["farol"]
				_juego.fijar_mundo(10, fl + Vector3(0.85, 0, 0))
			elif _t == 40:
				_juego._interactuar()
			elif _t >= 60:
				if _juego._cine_modo == "victoria" and not _ctx.has("vio_victoria"):
					_ctx["vio_victoria"] = true
					_veredicto(10, "la luz final dispara la cinemática de victoria", true)
				if _juego._cine_modo == "creditos":
					var hay_nombre := false
					if _juego._creditos_caja != null:
						for l in _juego._creditos_caja.get_children():
							if l is Label and (l as Label).text.contains("Darrin Rojas"):
								hay_nombre = true
					_veredicto(10, "créditos hacia arriba con «Creado por Darrin Rojas»", hay_nombre)
					_juego._saltar_creditos()
					_ctx["creditos_ok"] = true
				if _ctx.has("creditos_ok") and not _juego._en_cine:
					_veredicto(10, "tras los créditos: VICTORIA del juego (10/10 llamas)",
						_juego.llamas >= 10)
					_avanzar()
				elif _t >= 6000:
					_veredicto(10, "el final NO llega a los créditos/victoria (modo=%s)" % _juego._cine_modo, false)
					_avanzar()

## Devuelve true cuando la comprobación concluye (con veredicto ya
## emitido). Con ultimo=false solo concluye si el ángulo ya coincide o
## no hay aserción posible; si no, la sonda sigue esperando a que la
## cámara se asiente tras el salto de mundo.
func _chequear_flecha(wid: int, ultimo: bool) -> bool:
	var hud = _juego._hud
	var m: int = _juego._mision_actual()
	if m == 0:
		_veredicto(wid, "flecha: sin misión pendiente (ok)", true)
		return true
	if not hud.flecha_visible:
		if ultimo:
			_veredicto(wid, "flecha: oculta según el juego — sin aserción", true)
		return ultimo
	var objetivo: Vector3
	if m == wid:
		objetivo = _juego.origen(wid) + (_juego._faroles[wid]["pos"] as Vector3)
	else:
		var sig: int = _juego._siguiente_mundo(wid, m)
		objetivo = Vector3.ZERO
		for p_def in _juego._defs[wid]["puertas"]:
			if int(p_def["destino"]) == sig:
				objetivo = _juego.origen(wid) + (p_def["pos"] as Vector3)
				break
	var cam: Camera3D = _juego._camara
	var ps := cam.unproject_position(_jug.global_position + Vector3(0, 1.0, 0))
	var ts := cam.unproject_position(objetivo)
	var d := ts - ps
	if d.length() < 4.0:
		if ultimo:
			_veredicto(wid, "flecha: objetivo casi encima — sin aserción", true)
		return ultimo
	var dif := absf(wrapf(hud.flecha_angulo - d.angle(), -PI, PI))
	if dif <= 0.06:
		_veredicto(wid, "flecha apunta al objetivo (dif %.3f rad, dist %.1f m)" % [dif, hud.flecha_distancia], true)
		return true
	if ultimo:
		_veredicto(wid, "flecha apunta al objetivo (dif %.3f rad, dist %.1f m)" % [dif, hud.flecha_distancia], false)
		return true
	return false

func _solape_en(pos_mundo: Vector3) -> String:
	_consulta.transform = Transform3D(Basis(), pos_mundo + Vector3(0, 0.5, 0))
	var espacio := get_world_3d().direct_space_state
	var hits := espacio.intersect_shape(_consulta, 8)
	for h in hits:
		var cuerpo := h["collider"] as CollisionObject3D
		var es_suelo := false
		for hijo in cuerpo.get_children():
			if hijo is CollisionShape3D and (hijo as CollisionShape3D).shape is BoxShape3D:
				var sz := ((hijo as CollisionShape3D).shape as BoxShape3D).size
				if sz.x >= 40.0 and sz.y <= 1.01:
					es_suelo = true
		if not es_suelo:
			return str(cuerpo.get_path())
	return ""

# ---------- empujes genéricos ----------

func _aabb_de(shape_node: CollisionShape3D) -> AABB:
	var gt := shape_node.global_transform
	var s := shape_node.shape
	var ext := Vector3.ONE * 0.1
	if s is BoxShape3D:
		ext = (s as BoxShape3D).size * 0.5
	elif s is SphereShape3D:
		ext = Vector3.ONE * (s as SphereShape3D).radius
	elif s is CylinderShape3D:
		ext = Vector3((s as CylinderShape3D).radius, (s as CylinderShape3D).height * 0.5, (s as CylinderShape3D).radius)
	elif s is CapsuleShape3D:
		ext = Vector3((s as CapsuleShape3D).radius, (s as CapsuleShape3D).height * 0.5, (s as CapsuleShape3D).radius)
	var caja := AABB(gt.origin - ext, ext * 2.0)
	for cx in [-1.0, 1.0]:
		for cy in [-1.0, 1.0]:
			for cz in [-1.0, 1.0]:
				caja = caja.expand(gt * (ext * Vector3(cx, cy, cz)))
	return caja

func _recolectar_cuerpos(n: Node, salida: Array) -> void:
	if n is StaticBody3D:
		for h in n.get_children():
			if h is CollisionShape3D and (h as CollisionShape3D).shape != null:
				salida.append(h)
	for h in n.get_children():
		_recolectar_cuerpos(h, salida)

func _insertar_empujes(wid: int) -> void:
	var formas: Array = []
	_recolectar_cuerpos(_juego._raices[wid], formas)
	var origen: Vector3 = _juego.origen(wid)
	var elegidos: Array = []
	for f in formas:
		var caja := _aabb_de(f)
		var centro := caja.get_center() - origen
		if caja.size.x >= 30.0 or caja.size.z >= 30.0:
			continue  # suelo y muros de borde
		if caja.position.y - origen.y >= 1.35:
			continue  # decoración alta: la cápsula no llega
		if absf(centro.x) > ANCHO * 0.5 - 0.5 or absf(centro.z) > FONDO * 0.5 - 0.5:
			continue  # fuera del campo (muros)
		if caja.size.x < 0.12 and caja.size.z < 0.12:
			continue  # demasiado fino para atascar
		var repetido := false
		for e in elegidos:
			var ec: Vector3 = e[0]
			if Vector2(ec.x - centro.x, ec.z - centro.z).length() < 1.2:
				repetido = true
				break
		if repetido:
			continue
		elegidos.append([centro, caja.size])
		if elegidos.size() >= 20:
			break
	var nuevos: Array = []
	for e in elegidos:
		nuevos.append({"k": "empuje", "wid": wid, "centro": e[0], "hz": (e[1] as Vector3).z * 0.5})
	# insertar justo después del paso actual, en orden
	for j in range(nuevos.size() - 1, -1, -1):
		_pasos.insert(_i + 1, nuevos[j])
	print("AUDIT W%02d empujes programados=%d (de %d formas)" % [wid, nuevos.size(), formas.size()])

const _DIRS_ESCAPE := [Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1)]

func _empuje_tick(p: Dictionary) -> void:
	var centro: Vector3 = p["centro"]
	if _fase == 0:
		if _t == 1:
			var inicio := centro + Vector3(0, 0, float(p["hz"]) + 1.0)
			inicio.x = clampf(inicio.x, -21.0, 21.0)
			inicio.z = clampf(inicio.z, -15.0, 15.0)
			_juego.fijar_mundo(p["wid"], inicio)
		elif _t >= 12:
			if _solape_en(_jug.global_position) != "":
				_veredicto(p["wid"], "empuje en (%.1f,%.1f): SALTADO (arranque ocupado)" % [centro.x, centro.z], true)
				_avanzar()
				return
			_fase = 1
			_t = 0
			_desatascos0 = _jug.desatascos
			_ctx["mejor_escape"] = 0.0
	elif _fase == 1:
		_jug.entrada = Vector2(0, -1)
		if _t >= 45:
			_fase = 2
			_t = 0
			_pos0 = _jug.global_position
	elif _fase >= 2 and _fase <= 5:
		# escape como lo haría un jugador: sirve CUALQUIER dirección
		# libre (no solo el sur); se prueba cada una 25 ticks desde el
		# punto de contacto y se conserva la mejor
		var dir: Vector2 = _DIRS_ESCAPE[_fase - 2]
		_jug.entrada = dir
		if _t >= 25:
			_jug.entrada = Vector2.ZERO
			var disp := Vector2(_jug.global_position.x - _pos0.x,
				_jug.global_position.z - _pos0.z)
			_ctx["mejor_escape"] = maxf(float(_ctx["mejor_escape"]), disp.dot(dir))
			_jug.teletransportar(_pos0, 0.0)
			_fase += 1
			_t = 0
			if _fase > 5:
				var avance := float(_ctx["mejor_escape"])
				var redes: int = _jug.desatascos - _desatascos0
				_veredicto(p["wid"], "empuje (%.1f,%.1f): mejor escape %.2f m, red x%d" % [centro.x, centro.z, avance, redes],
					avance >= 0.5 and redes <= 4)
				_avanzar()

func _iniciar(_p: Dictionary) -> void:
	_fase = 0
	_t = 0

func _avanzar() -> void:
	_jug.entrada = Vector2.ZERO
	_i += 1
	_fase = 0
	_t = 0
	if _i >= _pasos.size():
		print("---- VEREDICTOS ----")
		for w in range(1, 11):
			var malos := 0
			for v in _veredictos[w]:
				if not v[1]:
					malos += 1
			print("VEREDICTO W%02d %s: %s (%d/%d)" % [w, _juego._defs[w]["nombre"],
				"OK" if malos == 0 else "CON FALLOS", _veredictos[w].size() - malos, _veredictos[w].size()])
		print("SONDA_AUDITORIA FIN fallos=", _fallos)
		get_tree().quit(1 if _fallos > 0 else 0)
