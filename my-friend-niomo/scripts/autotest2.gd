extends Node3D
## AUTOTEST 2 «My Friend Ñiomo» — la cadena del TROL (mundo 4), ruta táctil
## REAL. Preparación documentada: tras pulsar JUGAR de verdad, las llamas de
## los mundos 1-3 se encienden con la API de depuración (la cadena de
## misiones ya se prueba por tacto en el autotest 1) para poder entrar en
## Nieve Alta. Después todo es tacto real: puerta al mundo 4 → el trol ve a
## Ñiomo y lo persigue → Ñiomo CORRE (botón real) a un árbol hueco → el trol
## lo busca, se rinde y se DUERME (Zzz) → Ñiomo sale y enciende la llama 4.

var _juego: Node
var _palanca: Control
var _btn_correr: Button
var _btn_accion: Button
var _sub := 0
var _sub_t := 0
var _fase := "inicio"
var _t := 0
var _toque_activo := false
var _ultimo_reapunte := -100
var _ruta: Array = []
var _paso_ruta := 0
var _reintentos_trol := 0
var _correr_activo := false

const PRESUPUESTO := {
	"inicio": 120, "espera_juego": 300, "ruta_mundo4": 1800, "espera_mundo4": 400,
	"trol_caza": 2400, "trol_huye": 1500, "trol_duerme": 3600,
	"trol_emerge": 1800, "espera_llama4": 300, "victoria_setup": 100, "espera_victoria": 400,
}

func _ready() -> void:
	_juego = load("res://escenas/juego.tscn").instantiate()
	add_child(_juego)
	for h in _juego.get_children():
		if h is CanvasLayer and (h as CanvasLayer).layer == 2:
			h.visible = false
	_juego._we.environment.glow_enabled = false
	_juego._sol.shadow_enabled = false
	for id in _juego._climas.keys():
		(_juego._climas[id] as Node3D).visible = false
	_juego._luciernagas_hub.visible = false

func _log(m: String) -> void:
	print("AUTOTEST2 ", m)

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
				# preparación documentada: llamas 1-3 por API de depuración
				_juego.encender_farol_debug(1)
				_juego.encender_farol_debug(2)
				_juego.encender_farol_debug(3)
				_log("preparación OK (llamas 1-3 por depuración); a Nieve Alta")
				_ir("ruta_mundo4", [[1, -3.0, 6.5], [1, -3.0, 4.4], [1, -3.0, 2.2], [1, -3.0, -0.8], [1, -1.5, -3.8], [1, 0.0, -6.0], [1, 0.0, -10.8], [1, -8.0, -11.6], [1, -8.0, -12.35]])
		"ruta_mundo4":
			if _juego.mundo_actual == 4:
				_ir("espera_mundo4")
			elif _seguir_ruta(0.5):
				_ir("espera_mundo4")
		"espera_mundo4":
			if _toque_activo:
				_joy_release()
			if _juego.mundo_actual == 4:
				_log("puerta OK -> Nieve Alta")
				_ir("trol_caza")
		"trol_caza":
			var trol = _juego._troll
			if trol.estado == "persecucion":
				_log("el trol ha visto a Ñiomo y lo persigue")
				_correr(true)
				# escondite adaptativo: el árbol que más le cuesta al trol
				# alcanzar (lejos de él, cerca de Ñiomo), entrada por el sur
				var esc := [Vector3(-14, 0, 6.7), Vector3(12, 0, -11.3), Vector3(0, 0, -13.1)]
				var mejor: Vector3 = esc[0]
				var mejor_p := -1.0e9
				for e in esc:
					var g: Vector3 = _juego.origen(4) + e
					var p := g.distance_to(trol.global_position) - 1.6 * g.distance_to(jug.global_position)
					if p > mejor_p:
						mejor_p = p
						mejor = e
				_ir("trol_huye", [[4, mejor.x, mejor.z]])
			else:
				# cebo a distancia segura: esperar en (2,3) con CORRER ya
				# pulsado; el trol patrulla y lo ve desde lejos (visión 9,5 m)
				_correr(true)
				_conducir(_juego.origen(4) + Vector3(0, 0, 8), 0.8)
		"trol_huye":
			if _juego.mundo_actual == 4 and jug.global_position.distance_to(_juego.origen(4) + Vector3(-3, 0, 11.4)) < 1.2 and _juego._troll.estado != "persecucion":
				_reintentos_trol += 1
				if _reintentos_trol > 2:
					_terminar(false, "el trol atrapó a Ñiomo 3 veces")
					return
				_correr(false)
				_ir("trol_caza")
			elif _seguir_ruta(0.55):
				_correr(false)
				if not jug.escondido:
					_terminar(false, "Ñiomo llegó al árbol pero no quedó escondido")
					return
				_log("Ñiomo escondido en el árbol hueco")
				_ir("trol_duerme")
		"trol_duerme":
			if _toque_activo:
				_joy_release()
			if _juego._troll.estado == "dormido":
				_log("el trol se rindió y se durmió (Zzz)")
				_ir("trol_emerge", [[4, 9.0, -5.0], [4, 7.0, -2.0]])
		"trol_emerge":
			if _seguir_ruta():
				_sub = 0
				_sub_t = 0
				_ir("espera_llama4")
		"victoria_setup":
			for id in range(5, 11):
				_juego.encender_farol_debug(id)
			_ir("espera_victoria")
		"espera_victoria":
			if _juego._hud._victoria.visible:
				_log("VICTORIA OK: las 10 llamas encienden la celebración")
				_terminar(true)
		"espera_llama4":
			# v1.1: la ruta de emerge termina SOBRE la llama (0 m). Con la
			# v1.0 se encendía sola por proximidad; ahora debe seguir
			# apagada tras 50 frames pegado a ella y encenderse SOLO al
			# pulsar ACCIÓN (durante la siesta del trol).
			if _toque_activo:
				_joy_release()
			_sub_t += 1
			if _sub == 0:
				if _juego.llamas >= 4:
					_terminar(false, "la proximidad encendió la llama 4 sin pulsar ACCIÓN")
					return
				if _sub_t >= 50:
					_tap(_btn_accion.get_global_rect().get_center())
					_sub = 1
					_sub_t = 0
			elif _juego.llamas >= 4:
				_log("llama de Nieve Alta encendida tras la siesta del trol (solo con ACCIÓN)")
				_sub = 0
				_sub_t = 0
				_ir("victoria_setup")
			elif _sub_t > 200:
				_terminar(false, "ACCIÓN no encendió la llama 4")
			elif _t > 280:
				_terminar(false, "no se encendió la llama 4")
