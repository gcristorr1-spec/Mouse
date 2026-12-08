extends Node3D
## AUTOTEST 3 «My Friend Ñiomo» — PRUEBA DE LA CADENA DE MISIONES 1→10
## (requisito expreso de Darrin, 2026-12-08): completar la misión N debe
## dejar PASAR de verdad por la puerta del mundo N+1. Todo el paso por
## puertas y las llegadas son con tacto real (palanca virtual), sin
## teletransportes. Las piernas 1→2 y 3→4 se juegan ENTERAS (la llama se
## enciende pulsando ACCIÓN junto a ella, con espera previa que prueba
## que la proximidad NO la enciende); en las demás piernas la llama se
## enciende con la API de depuración documentada (encender_farol_debug,
## la misma preparación que usa el autotest 2), pero el CRUCE de cada
## puerta y la llegada junto a su puerta espejo son siempre reales.
## Antes de cada cruce se exige que la puerta sea ya un portal vivo.

var _juego: Node
var _palanca: Control
var _btn_correr: Button
var _btn_accion: Button
var _fase := "inicio"
var _t := 0
var _toque_activo := false
var _ultimo_reapunte := -100
var _ruta: Array = []
var _paso_ruta := 0
var _correr_activo := false

var _pasos: Array = []
var _paso_actual: Array = []
var _t_paso := 0
var _sub := 0
var _sub_t := 0
var _mundo_paso := 0

const PRESUPUESTO := {
	"inicio": 120, "espera_juego": 300, "cadena": 90000,
}

func _ready() -> void:
	_juego = load("res://escenas/juego.tscn").instantiate()
	add_child(_juego)
	# v1.2: los hostigadores de los mundos 5/6/7 se apagan SOLO en esta
	# suite (su flag `activo` existe para eso): la cadena mide puertas y
	# llamas con determinismo, y las criaturas se prueban VIVAS en la
	# sonda_bichos. LA SOMBRA del mundo 10, en cambio, queda ACTIVA:
	# la pierna final la verifica cazando (ver paso «sombra_viva»).
	for wid in _juego._hostigadores.keys():
		(_juego._hostigadores[wid] as Hostigadores).activo = false
	_log("hostigadores 5/6/7 en paz (se prueban vivos en sonda_bichos); la Sombra queda activa")
	for h in _juego.get_children():
		if h is CanvasLayer and (h as CanvasLayer).layer == 2:
			h.visible = false
	_juego._we.environment.glow_enabled = false
	_juego._sol.shadow_enabled = false
	for id in _juego._climas.keys():
		(_juego._climas[id] as Node3D).visible = false
	_juego._luciernagas_hub.visible = false

func _log(m: String) -> void:
	print("AUTOTEST3 ", m)

func _terminar(ok: bool, motivo := "") -> void:
	_log("PASS" if ok else "FAIL " + motivo)
	get_tree().quit(0 if ok else 1)

func _ir(fase: String, ruta: Array = []) -> void:
	_fase = fase
	_t = 0
	_ruta = ruta
	_paso_ruta = 0

func _buscar_boton(n: Node, texto: String) -> Button:
	if n is Button and (n as Button).text.to_upper().contains(texto):
		return n as Button
	for h in n.get_children():
		var r := _buscar_boton(h, texto)
		if r != null:
			return r
	return null

func _fisica(p: Vector2) -> Vector2:
	var f := Vector2(get_window().size) / Vector2(1280.0, 720.0)
	return p * f

func _tap(pos: Vector2) -> void:
	for pr in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = _fisica(pos)
		e.pressed = pr
		Input.parse_input_event(e)

func _joy_press() -> void:
	var e := InputEventScreenTouch.new()
	e.index = 1
	e.position = _fisica(_palanca.get_global_rect().get_center())
	e.pressed = true
	Input.parse_input_event(e)
	_toque_activo = true

func _joy_drag(dir: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 1
	e.position = _fisica(_palanca.get_global_rect().get_center() + dir * 78.0)
	e.relative = dir * 10.0
	Input.parse_input_event(e)

func _joy_release() -> void:
	var e := InputEventScreenTouch.new()
	e.index = 1
	e.position = _fisica(_palanca.get_global_rect().get_center())
	e.pressed = false
	Input.parse_input_event(e)
	_toque_activo = false

func _correr(on: bool) -> void:
	if _btn_correr == null or on == _correr_activo:
		return
	_correr_activo = on
	var e := InputEventScreenTouch.new()
	e.index = 2
	e.position = _fisica(_btn_correr.get_global_rect().get_center())
	e.pressed = on
	Input.parse_input_event(e)

var _dest_chequeo := Vector3(9999, 0, 9999)
var _pos_chequeo := Vector3.ZERO
var _frame_chequeo := 0
var _desvio := 0
var _lado_desvio := 1.0

func _conducir(destino: Vector3, tol := 0.6) -> bool:
	var jug = _juego._jugador
	var d := Vector2(destino.x - jug.global_position.x, destino.z - jug.global_position.z)
	if d.length() <= tol:
		if _toque_activo:
			_joy_release()
		return true
	if not _toque_activo:
		_joy_press()
	var ahora := Engine.get_physics_frames()
	if destino != _dest_chequeo:
		_dest_chequeo = destino
		_pos_chequeo = jug.global_position
		_frame_chequeo = ahora
		_desvio = 0
	elif ahora - _frame_chequeo > 60:
		if jug.global_position.distance_to(_pos_chequeo) < 0.2:
			_desvio = 55
			_lado_desvio *= -1.0
		_pos_chequeo = jug.global_position
		_frame_chequeo = ahora
	if ahora - _ultimo_reapunte >= 9:
		_ultimo_reapunte = ahora
		var dirn := d.normalized()
		if _desvio > 0:
			_desvio -= 9
			dirn = Vector2(-dirn.y, dirn.x) * _lado_desvio
		_joy_drag(dirn)
	return false

func _seguir_ruta(tol := 0.65) -> bool:
	if _paso_ruta >= _ruta.size():
		return true
	var p: Array = _ruta[_paso_ruta]
	var destino: Vector3 = _juego.origen(int(p[0])) + Vector3(float(p[1]), 0, float(p[2]))
	if _conducir(destino, tol):
		_paso_ruta += 1
		return _paso_ruta >= _ruta.size()
	return false

# ------------------------------------------------------------ la cadena
func _puerta_de(mundo: int, destino: int) -> Puerta:
	for p in _juego._puertas[mundo]:
		if (p as Puerta).destino == destino:
			return p
	return null

## Punto exacto donde el juego deja a Ñiomo al cruzar a `mundo` por la
## puerta de etiqueta `tag` (misma fórmula que juego._cambiar_mundo).
func _llegada_esperada(mundo: int, tag: String) -> Vector3:
	for p_def in _juego._defs[mundo]["puertas"]:
		if String(p_def["tag"]) == tag:
			if p_def.has("llegada"):
				return _juego.origen(mundo) + (p_def["llegada"] as Vector3)
			var lp: Vector3 = p_def["pos"]
			var hc := Vector2(-lp.x, -lp.z)
			if hc.length() < 0.5:
				hc = Vector2(sin(float(p_def["ry"])), cos(float(p_def["ry"])))
			else:
				hc = hc.normalized()
			return _juego.origen(mundo) + lp + Vector3(hc.x, 0, hc.y) * 2.1
	return Vector3.ZERO

func _preparar_cadena() -> void:
	_pasos = [
		["portal", 1, 2, false],
		["farol_accion", 1, [[1, -3.0, 6.5], [1, -3.0, 4.4], [1, -3.0, 2.2], [1, -3.0, -0.8], [1, 0.0, -3.0], [1, 3.4, -4.2]]],
		["portal", 1, 2, true],
		["cruzar", 2, "hub", [[1, 0.0, -6.0], [1, 0.0, -10.8], [1, -16.0, -11.6], [1, -16.0, -12.6]]],
		["farol_debug", 2],
		["cruzar", 1, "m02", [[2, -2.0, 6.0], [2, 0.0, 14.2]]],
		["portal", 1, 3, true],
		["cruzar", 3, "hub", [[1, -12.0, -11.6], [1, -12.0, -12.6]]],
		["farol_accion", 3, [[3, -6.0, -4.0], [3, 2.0, 0.0], [3, 8.0, 3.5], [3, 10.0, 4.8]]],
		["cruzar", 1, "m03", [[3, 2.0, 0.0], [3, -6.0, -4.0], [3, -12.0, -9.5], [3, -14.0, -11.0]]],
		["portal", 1, 4, true],
		["cruzar", 4, "hub", [[1, -8.0, -11.6], [1, -8.0, -12.6]]],
		["farol_debug", 4],
		["cruzar", 1, "m04", [[4, -3.0, 14.1]]],
		["portal", 1, 5, true],
		["cruzar", 5, "hub", [[1, -4.0, -11.6], [1, -4.0, -12.6]]],
		["farol_debug", 5],
		["cruzar", 1, "m05", [[5, 4.0, 14.1]]],
		["portal", 1, 6, true],
		["cruzar", 6, "hub", [[1, 0.0, -11.6], [1, 0.0, -12.6]]],
		["farol_debug", 6],
		["cruzar", 1, "m06", [[6, -6.0, 14.1]]],
		["portal", 1, 7, true],
		["cruzar", 7, "hub", [[1, 4.0, -11.6], [1, 4.0, -12.6]]],
		["farol_debug", 7],
		["cruzar", 1, "m07", [[7, -8.0, 14.2]]],
		["portal", 1, 8, true],
		["cruzar", 8, "hub", [[1, 3.4, -6.4], [1, 9.8, -6.4], [1, 9.8, -11.4], [1, 8.0, -11.7], [1, 8.0, -12.6]]],
		["farol_debug", 8],
		["cruzar", 1, "m08", [[8, -4.0, 14.1]]],
		["portal", 1, 9, true],
		["cruzar", 9, "hub", [[1, 12.0, -11.6], [1, 12.0, -12.6]]],
		["farol_debug", 9],
		["cruzar", 1, "m09", [[9, 6.0, 14.1]]],
		["portal", 1, 10, true],
		["cruzar", 10, "hub", [[1, 16.0, -11.6], [1, 16.0, -12.6]]],
		["sombra_viva", 90],
	]

func _iniciar_paso() -> void:
	_t_paso = 0
	_sub = 0
	_sub_t = 0
	_mundo_paso = _juego.mundo_actual
	var tipo := String(_paso_actual[0])
	match tipo:
		"farol_accion":
			_ruta = _paso_actual[2]
			_paso_ruta = 0
			_correr(false)
			_log("paso: llama del mundo %d JUGADA (ruta + ACCIÓN)" % int(_paso_actual[1]))
		"cruzar":
			_ruta = _paso_actual[3]
			_paso_ruta = 0
			_correr(true)
			_log("paso: cruzar al mundo %d por tacto real (desde %s)" % [int(_paso_actual[1]), str(_juego._jugador.global_position)])

func _fin_paso() -> void:
	if _toque_activo:
		_joy_release()
	_correr(false)
	_paso_actual = []

func _ejecutar_paso() -> void:
	_t_paso += 1
	if _t_paso > 4200:
		_terminar(false, "timeout en el paso %s (mundo %d, pos %s)" % [str(_paso_actual), _juego.mundo_actual, str(_juego._jugador.global_position)])
		return
	var tipo := String(_paso_actual[0])
	match tipo:
		"sombra_viva":
			# v1.2: con la Sombra ACTIVA en el mundo 10, se verifica que
			# existe, que está presente y despierta, y que CIERRA
			# distancia sobre Ñiomo sin alcanzarlo aún (nace a ~34 m;
			# en 90 frames recorta ~7 m: caza de verdad, sin muerte
			# todavía — la muerte y su cinemática se prueban en la
			# sonda_auditoria2).
			var s = _juego._sombra
			if s == null:
				_terminar(false, "no existe la Sombra en el mundo 10")
				return
			if _sub == 0:
				if not (s.activo and s.presente):
					_terminar(false, "la Sombra no está activa y presente en el mundo 10")
					return
				_pos_chequeo = s.global_position
				_sub = 1
				_sub_t = 0
			else:
				_sub_t += 1
				if _juego._en_cine:
					_terminar(false, "la Sombra alcanzó a Ñiomo durante la verificación (demasiado rápida)")
					return
				if _sub_t >= int(_paso_actual[1]):
					var d0: float = _pos_chequeo.distance_to(_juego._jugador.global_position)
					var d1: float = s.global_position.distance_to(_juego._jugador.global_position)
					if not (d1 < d0 - 2.0):
						_terminar(false, "la Sombra no cierra distancia (%.1f → %.1f m)" % [d0, d1])
						return
					_log("SOMBRA VIVA OK: caza activa en el mundo 10 (%.1f → %.1f m)" % [d0, d1])
					_fin_paso()
		"portal":
			var puerta := _puerta_de(int(_paso_actual[1]), int(_paso_actual[2]))
			var esperado := bool(_paso_actual[3])
			if puerta == null:
				_terminar(false, "no existe la puerta %d→%d" % [int(_paso_actual[1]), int(_paso_actual[2])])
				return
			if puerta.es_portal != esperado:
				_terminar(false, "puerta %d→%d: portal=%s, se esperaba %s" % [int(_paso_actual[1]), int(_paso_actual[2]), str(puerta.es_portal), str(esperado)])
				return
			_log("puerta %d→%d %s OK" % [int(_paso_actual[1]), int(_paso_actual[2]), "ABIERTA (portal vivo)" if esperado else "CERRADA (plain)"])
			_fin_paso()
		"farol_debug":
			var m := int(_paso_actual[1])
			_juego.encender_farol_debug(m)
			if not bool(_juego._faroles[m]["encendido"]):
				_terminar(false, "la depuración no encendió la llama %d" % m)
				return
			_log("llama %d encendida (preparación por depuración)" % m)
			_fin_paso()
		"farol_accion":
			var m2 := int(_paso_actual[1])
			if _sub == 0:
				if _seguir_ruta():
					_sub = 1
					_sub_t = 0
			elif _sub == 1:
				_sub_t += 1
				if bool(_juego._faroles[m2]["encendido"]):
					_terminar(false, "la proximidad encendió la llama %d sin ACCIÓN" % m2)
					return
				if _sub_t >= 50:
					_tap(_btn_accion.get_global_rect().get_center())
					_sub = 2
					_sub_t = 0
			else:
				_sub_t += 1
				if bool(_juego._faroles[m2]["encendido"]):
					_log("llama %d encendida con ACCIÓN OK" % m2)
					_fin_paso()
				elif _sub_t > 200:
					_terminar(false, "ACCIÓN no encendió la llama %d" % m2)
		"cruzar":
			var destino := int(_paso_actual[1])
			if _juego.mundo_actual == destino:
				if _toque_activo:
					_joy_release()
				var esp := _llegada_esperada(destino, String(_paso_actual[2]))
				var d: float = _juego._jugador.global_position.distance_to(esp)
				if d > 2.4:
					_terminar(false, "cruzó al mundo %d pero lejos de su puerta espejo (%.2f m)" % [destino, d])
					return
				_log("cruce OK → mundo %d, junto a su puerta espejo (%.2f m)" % [destino, d])
				_fin_paso()
			elif _juego.mundo_actual != _mundo_paso:
				_terminar(false, "cruzó a un mundo inesperado (%d) en el frame %d del paso; pos al llegar=%s" % [_juego.mundo_actual, _t_paso, str(_juego._jugador.global_position)])
			elif _sub == 0:
				if _seguir_ruta(0.5):
					_sub = 1
					_sub_t = 0
			elif _sub == 1:
				# Gracia: si Ñiomo entró en el área durante el fundido o
				# el enfriamiento de 1,2 s tras el cruce anterior, el
				# juego reintenta solo (puerta_cerca); se espera de pie.
				_sub_t += 1
				if _sub_t >= 150:
					_paso_ruta = 0
					_sub = 2
					_sub_t = 0
			elif _sub == 2:
				# Segundo intento: salir del área y volver a entrar.
				if _seguir_ruta(0.5):
					_sub = 3
					_sub_t = 0
			else:
				_sub_t += 1
				if _sub_t > 150:
					_terminar(false, "ruta agotada sin cruzar al mundo %d (¿puerta cerrada?)" % destino)

func _physics_process(_delta: float) -> void:
	_t += 1
	var jug = _juego._jugador
	if PRESUPUESTO.has(_fase) and _t > int(PRESUPUESTO[_fase]):
		_terminar(false, "timeout en fase " + _fase + " pos=" + str(jug.global_position))
		return
	match _fase:
		"inicio":
			if _t >= 30:
				var b := _buscar_boton(_juego._hud, "JUGAR")
				if b == null:
					_terminar(false, "botón JUGAR no encontrado")
					return
				_tap(b.get_global_rect().get_center())
				_ir("espera_juego")
		"espera_juego":
			if _juego.estado == "JUEGO":
				_palanca = _juego._hud.palanca
				_btn_correr = _buscar_boton(_juego._hud, "CORRER")
				_btn_accion = _buscar_boton(_juego._hud, "ACCIÓN")
				if _palanca == null or _btn_correr == null or _btn_accion == null:
					_terminar(false, "controles no visibles")
					return
				_preparar_cadena()
				_log("cadena preparada: %d pasos para recorrer 1→2→…→10" % _pasos.size())
				_ir("cadena")
		"cadena":
			if _paso_actual.is_empty():
				if _pasos.is_empty():
					_log("CADENA COMPLETA 1→2→3→4→5→6→7→8→9→10 OK")
					_terminar(true)
					return
				_paso_actual = _pasos.pop_front()
				_iniciar_paso()
			else:
				_ejecutar_paso()
