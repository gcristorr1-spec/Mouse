extends Node3D
## AUTOTEST «My Friend Ñiomo» — ruta táctil REAL (Input.parse_input_event).
## Prueba: horizontal · menú JUGAR · la orilla bloquea sin puente · el puente
## es el único cruce · puerta CERRADA por misión (mundo 2 exige la llama del
## hub) · llama del hub abre la puerta · mundo 2 y su llama · retorno ·
## oclusión (detrás de una casa se diluye) · mundo 4: el trol caza, Ñiomo se
## esconde en un árbol hueco, el trol se rinde y se DUERME, Ñiomo sale y
## enciende la llama 4. Atajo documentado: la llama del mundo 3 se enciende
## con la API de depuración como preparación para entrar al mundo 4.

var _juego: Node
var _palanca: Control
var _btn_correr: Button
var _fase := "inicio"
var _t := 0
var _toque_activo := false
var _ultimo_reapunte := -100
var _btn_saltar: Button
var _btn_accion: Button
var _sub := 0
var _sub_t := 0
var _y0 := 0.0
var _pos_deriva := Vector3.ZERO
var _ruta: Array = []
var _paso_ruta := 0
var _cruzo_por_puente := false
var _z_prev := 99.0
var _reintentos_trol := 0
var _correr_activo := false

const PRESUPUESTO := {
	"inicio": 120, "espera_juego": 300, "sonda_orilla": 900, "empuja_orilla": 200,
	"salto": 800, "interactua": 400, "ruta_puerta": 2800, "espera_bloqueo": 200, "ruta_llama_hub": 2000,
	"espera_llama_hub": 300, "flecha_1": 200, "ruta_mundo2": 2400, "espera_mundo2": 400,
	"flecha_2": 200, "ruta_llama2": 1200, "interactua2": 400, "ruta_retorno": 900,
	"espera_hub": 400, "ruta_tras_casa": 1200, "espera_oclusion": 400,
	"ruta_salir_casa": 900, "espera_limpio": 500, "atasco": 1000, "pausa": 400,
	"ruta_mundo4": 2800,
	"espera_mundo4": 400, "trol_caza": 1800, "trol_huye": 1200,
	"trol_duerme": 3000, "trol_emerge": 1500, "espera_llama4": 300,
}

func _ready() -> void:
	# El arnés sigue vivo con el árbol en pausa (prueba de pausa v1.1).
	process_mode = Node.PROCESS_MODE_ALWAYS
	_juego = load("res://escenas/juego.tscn").instantiate()
	add_child(_juego)
	# …pero el juego debe quedar PAUSABLE como en la app real (donde es
	# la raíz): si heredara el ALWAYS del arnés, su _process seguiría
	# corriendo en pausa y la prueba de «mundo congelado» mentiría.
	_juego.process_mode = Node.PROCESS_MODE_PAUSABLE
	# El autotest prueba lógica/colisiones/puertas/trol, no el post: se apagan
	# tilt-shift, glow, sombras y partículas para que la VM no frene la física.
	for h in _juego.get_children():
		if h is CanvasLayer and (h as CanvasLayer).layer == 2:
			h.visible = false
	_juego._we.environment.glow_enabled = false
	_juego._sol.shadow_enabled = false
	for id in _juego._climas.keys():
		(_juego._climas[id] as Node3D).visible = false
	_juego._luciernagas_hub.visible = false

func _log(m: String) -> void:
	print("AUTOTEST ", m)

func _terminar(ok: bool, motivo := "") -> void:
	if ok:
		_log("PASS")
	else:
		_log("FAIL " + motivo)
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

## Los eventos parseados van en píxeles físicos; los controles viven en el
## espacio canvas 1280×720 (stretch canvas_items).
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
	e.position = _fisica(_palanca.get_global_rect().get_center() + dir * 70.0)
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

## Conduce al jugador hacia un punto global; true al llegar.
## Anti-atasco: si apenas avanza en 150 frames, desvia perpendicular 45 frames.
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
	elif ahora - _frame_chequeo > 150:
		if jug.global_position.distance_to(_pos_chequeo) < 0.2:
			_desvio = 45
		_pos_chequeo = jug.global_position
		_frame_chequeo = ahora
	if ahora - _ultimo_reapunte >= 9:
		_ultimo_reapunte = ahora
		var dirn := d.normalized()
		if _desvio > 0:
			_desvio -= 9
			dirn = Vector2(-dirn.y, dirn.x)
		_joy_drag(dirn)
	return false

## Sigue la ruta actual; true al completar el último punto.
## v1.1: comprueba la flecha guía contra el objetivo REAL esperado: el
## ángulo debe coincidir con la proyección de cámara de ese objetivo
## (calculada aquí de forma independiente) y caer en el cuadrante
## noroeste de pantalla (las dos metas comprobadas están al noroeste
## de Ñiomo); la distancia debe ser la real al objetivo (±1,5 m).
func _chequear_flecha(objetivo: Vector3, nombre: String) -> bool:
	var hud = _juego._hud
	if not hud.flecha_visible:
		_terminar(false, nombre + ": la flecha guía no está visible")
		return false
	var cam = _juego._camara
	var ps: Vector2 = cam.unproject_position(_juego._jugador.global_position + Vector3(0, 1.0, 0))
	var ts: Vector2 = cam.unproject_position(objetivo)
	var esperado: float = (ts - ps).angle()
	var dif := absf(wrapf(hud.flecha_angulo - esperado, -PI, PI))
	if dif > 0.06:
		_terminar(false, "%s: ángulo flecha %.3f vs esperado %.3f" % [nombre, hud.flecha_angulo, esperado])
		return false
	# Noroeste en pantalla: izquierda y arriba. La componente «arriba» se
	# acorta por la perspectiva de la cámara inclinada (el norte del
	# suelo se proyecta comprimido), así que la ventana llega casi hasta
	# el oeste franco (-3,05) sin dejar de exigir izquierda+arriba.
	if hud.flecha_angulo > -1.85 or hud.flecha_angulo < -3.05:
		_terminar(false, "%s: la flecha no apunta al noroeste (%.2f)" % [nombre, hud.flecha_angulo])
		return false
	var dist_esp: float = _juego._jugador.global_position.distance_to(objetivo)
	if absf(hud.flecha_distancia - dist_esp) > 1.5:
		_terminar(false, "%s: distancia flecha %.1f vs real %.1f" % [nombre, hud.flecha_distancia, dist_esp])
		return false
	_log("%s OK (ángulo %.2f, distancia %.0f m)" % [nombre, hud.flecha_angulo, hud.flecha_distancia])
	return true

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
				var vp := get_viewport().get_visible_rect().size
				if vp.x <= vp.y:
					_terminar(false, "la ventana no es horizontal: %s" % vp)
					return
				_log("horizontal OK %s" % vp)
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
				_btn_saltar = _buscar_boton(_juego._hud, "SALTAR")
				_btn_accion = _buscar_boton(_juego._hud, "ACCIÓN")
				if _palanca == null or not _palanca.visible or _btn_correr == null or _btn_saltar == null or _btn_accion == null:
					_terminar(false, "controles no visibles en juego")
					return
				_log("menu OK, palanca y botones CORRER/SALTAR/ACCIÓN visibles")
				# v1.1: botón de pausa visible y puerta al mundo 2 PLAIN
				# (sin portal) antes de cumplir la primera misión
				if _juego._hud._btn_pausa == null or not _juego._hud._btn_pausa.visible:
					_terminar(false, "botón de pausa (II) no visible en juego")
					return
				var p02: Puerta = null
				for p in _juego._puertas[1]:
					if (p as Puerta).destino == 2:
						p02 = p
				if p02 == null or p02.es_portal or p02._portal_raiz.visible:
					_terminar(false, "la puerta al mundo 2 ya nace como portal (debe ser plain)")
					return
				_log("pausa presente OK · puerta cerrada = plain, sin portal OK")
				_ir("salto")
		"salto":
			_sub_t += 1
			match _sub:
				0:
					_y0 = jug.global_position.y
					_tap(_btn_saltar.get_global_rect().get_center())
					_sub = 1
					_sub_t = 0
				1:
					if jug.global_position.y > _y0 + 0.45:
						_sub = 2
						_sub_t = 0
					elif _sub_t > 120:
						_terminar(false, "el salto no elevó a Ñiomo")
						return
				2:
					if jug.is_on_floor() and absf(jug.global_position.y - _y0) < 0.08:
						_joy_press()
						_joy_drag(Vector2.RIGHT)
						_sub = 3
						_sub_t = 0
					elif _sub_t > 200:
						_terminar(false, "Ñiomo no aterrizó del salto")
						return
				3:
					if _sub_t >= 50:
						_joy_release()
						_sub = 4
						_sub_t = 0
				4:
					if _sub_t == 30:
						_pos_deriva = jug.global_position
					elif _sub_t >= 120:
						if jug.global_position.distance_to(_pos_deriva) > 0.06:
							_terminar(false, "la palanca deriva tras soltar")
							return
						_log("salto OK (arco y aterrizaje) · palanca sin deriva OK")
						_sub = 0
						_ir("sonda_orilla", [[1, 6.0, 5.2]])
		"sonda_orilla":
			if _seguir_ruta():
				_ir("empuja_orilla")
		"empuja_orilla":
			_conducir(_juego.origen(1) + Vector3(6, 0, 0.5), 0.2)
			if _t >= 150:
				if jug.global_position.z < 3.3:
					_terminar(false, "cruzó el arroyo sin puente (z=%.2f)" % jug.global_position.z)
					return
				_log("orilla bloquea OK (z=%.2f)" % jug.global_position.z)
				if _toque_activo:
					_joy_release()
				_ir("ruta_puerta", [[1, -3.0, 6.5], [1, -3.0, 4.4], [1, -3.0, 2.2], [1, -3.0, -0.8], [1, -1.5, -3.8], [1, 0.0, -6.0], [1, 0.0, -10.8], [1, -12.0, -11.6], [1, -12.0, -12.35]])
		"ruta_puerta":
			if _seguir_ruta(0.5):
				_ir("espera_bloqueo")
			if _z_prev > 2.4 and jug.global_position.z <= 2.4 and absf(jug.global_position.x + 3.0) < 1.8:
				_cruzo_por_puente = true
			_z_prev = jug.global_position.z
		"espera_bloqueo":
			if _toque_activo:
				_joy_release()
			if _t >= 100:
				if not _cruzo_por_puente:
					_terminar(false, "no consta cruce por el puente")
					return
				if _juego.mundo_actual != 1:
					_terminar(false, "la puerta cerrada dejó pasar al mundo 2")
					return
				if _juego.ultimo_bloqueo == "":
					_terminar(false, "la puerta del mundo 2 no avisó del bloqueo")
					return
				_log("puente OK · puerta cerrada por misión OK (aviso: %s)" % _juego.ultimo_bloqueo)
				_ir("ruta_llama_hub", [[1, -12.0, -11.6], [1, 0.0, -10.8], [1, 0.0, -6.0], [1, 3.4, -4.2]])
		"ruta_llama_hub":
			if _seguir_ruta():
				_sub = 0
				_sub_t = 0
				_ir("interactua")
		"interactua":
			# v1.1 reforzado: Ñiomo queda a 0,8 m de la llama (DENTRO del
			# radio del área vieja) y espera 50 frames: NO debe encenderse
			# sola; solo al pulsar ACCIÓN.
			if _toque_activo:
				_joy_release()
			_sub_t += 1
			if _sub == 0:
				if _juego.llamas >= 1:
					_terminar(false, "la proximidad encendió la llama antes de pulsar ACCIÓN")
					return
				if _sub_t >= 50:
					if not _juego._hud.accion_brillo:
						_terminar(false, "el botón ACCIÓN no brilló junto a la llama")
						return
					_tap(_btn_accion.get_global_rect().get_center())
					_sub = 1
					_sub_t = 0
			elif _juego.llamas >= 1:
				_log("proximidad NO enciende (espera a 0,8 m) · botón ACCIÓN enciende la llama OK")
				_sub = 0
				_sub_t = 0
				_ir("espera_llama_hub")
		"espera_llama_hub":
			if _toque_activo:
				_joy_release()
			if _juego.llamas >= 1:
				if not _juego.desbloqueado(2):
					_terminar(false, "la llama del hub no desbloqueó el mundo 2")
					return
				# v1.1: al cumplirse la misión, la puerta se vuelve portal
				# vivo EN EL ACTO (destello del destino visible)
				var p02b: Puerta = null
				for p in _juego._puertas[1]:
					if (p as Puerta).destino == 2:
						p02b = p
				if p02b == null or not p02b.es_portal or not p02b._portal_raiz.visible or not p02b._destello.visible:
					_terminar(false, "la puerta al mundo 2 no se abrió como portal vivo")
					return
				_log("llama hub OK · mundo 2 desbloqueado · portal vivo abierto OK")
				_sub_t = 0
				_ir("flecha_1")
		"flecha_1":
			# tras la misión 1, la flecha debe apuntar a la puerta del
			# mundo 2 (siguiente salto), no a la llama ya encendida
			_sub_t += 1
			if _sub_t >= 25:
				_sub_t = 0
				if not _chequear_flecha(_juego.origen(1) + Vector3(-16, 0, -12.5), "flecha→puerta mundo 2"):
					return
				_ir("ruta_mundo2", [[1, 0.0, -6.0], [1, 0.0, -10.8], [1, -19.0, -10.9], [1, -16.0, -11.6], [1, -16.0, -12.35]])
		"ruta_mundo2":
			if _juego.mundo_actual == 2:
				_ir("espera_mundo2")
			elif _seguir_ruta(0.5):
				_ir("espera_mundo2")
		"espera_mundo2":
			if _toque_activo:
				_joy_release()
			if _juego.mundo_actual == 2:
				_log("puerta OK -> Bosque Verde")
				_sub_t = 0
				_ir("flecha_2")
		"flecha_2":
			# en el mundo 2, la flecha debe apuntar a SU llama (misión 2)
			_sub_t += 1
			if _sub_t >= 25:
				_sub_t = 0
				if not _chequear_flecha(_juego.origen(2) + Vector3(-5, 0, -4), "flecha→llama mundo 2"):
					return
				_ir("ruta_llama2", [[2, -2.0, 6.0], [2, -5.0, -2.8]])
		"ruta_llama2":
			if _seguir_ruta():
				_sub = 0
				_sub_t = 0
				_ir("interactua2")
		"interactua2":
			# la ruta termina a 1,2 m de la llama (dentro del radio del
			# área vieja): esperar NO debe encenderla; ACCIÓN sí
			if _toque_activo:
				_joy_release()
			_sub_t += 1
			if _sub == 0:
				if _juego.llamas >= 2:
					_terminar(false, "la proximidad encendió la llama del mundo 2")
					return
				if _sub_t >= 50:
					_tap(_btn_accion.get_global_rect().get_center())
					_sub = 1
					_sub_t = 0
			elif _juego.llamas >= 2:
				_log("llama mundo 2 OK (solo con ACCIÓN)")
				_sub = 0
				_sub_t = 0
				_ir("ruta_retorno", [[2, -2.0, 6.0], [2, 0.0, 13.7]])
		"ruta_retorno":
			if _juego.mundo_actual == 1:
				_ir("espera_hub")
			elif _seguir_ruta(0.5):
				_ir("espera_hub")
		"espera_hub":
			if _toque_activo:
				_joy_release()
			if _juego.mundo_actual == 1:
				_log("retorno OK -> Aldea Serena")
				_ir("ruta_tras_casa", [[1, -12.0, -11.6], [1, -6.5, -11.6], [1, -6.5, -10.9]])
		"ruta_tras_casa":
			if _seguir_ruta(0.5):
				_ir("espera_oclusion")
		"espera_oclusion":
			if _toque_activo:
				_joy_release()
			if _juego.oclusion_activa():
				_log("oclusión OK: la casa se diluye tras Ñiomo")
				_ir("ruta_salir_casa", [[1, -12.0, -11.6]])
			elif _t > 380:
				_terminar(false, "la casa no se diluyó con Ñiomo detrás")
		"ruta_salir_casa":
			if _seguir_ruta():
				_ir("espera_limpio")
		"espera_limpio":
			if _toque_activo:
				_joy_release()
			if not _juego.oclusion_activa():
				_log("oclusión se restaura OK")
				_sub = 0
				_sub_t = 0
				_ir("atasco")
			elif _t > 480:
				_terminar(false, "la oclusión no se restauró al salir")
		"atasco":
			# v1.1, el «se queda pegado» de Darrin, en dos escenas reales:
			# (a) la raja entre la orilla del arroyo y el puente: empujar
			# al sur a la cuña y luego salir al este (la red anti-atascos
			# debe liberarlo); (b) una puerta CERRADA (m05 a estas
			# alturas de la suite): su hoja sólida no debe dejarle pasar
			# a través ni dejarle pegado contra ella.
			_sub_t += 1
			match _sub:
				0:
					_juego.fijar_mundo(1, Vector3(-4.65, 0, 4.6))
					_joy_press()
					_joy_drag(Vector2.DOWN)
					_sub = 1
					_sub_t = 0
				1:
					if _sub_t == 40:
						_pos_deriva = jug.global_position
						_joy_drag(Vector2.RIGHT)
					elif _sub_t % 15 == 0:
						_joy_drag(Vector2.RIGHT if _sub_t > 40 else Vector2.DOWN)
					if _sub_t >= 150:
						_joy_release()
						var d := Vector2(jug.global_position.x - _pos_deriva.x, jug.global_position.z - _pos_deriva.z).length()
						if d < 0.6:
							_terminar(false, "atasco en la raja del arroyo: avance %.2f (red x%d)" % [d, jug.desatascos])
							return
						_log("anti-atasco OK: sale de la raja del arroyo (avance %.2f, red x%d)" % [d, jug.desatascos])
						_sub = 2
						_sub_t = 0
				2:
					# OJO: a estas alturas de la suite m02 y m03 ya están
					# ABIERTAS (llamas 1-2 encendidas). La puerta cerrada
					# de verdad es m05 (al mundo 5 le falta la llama 4).
					_juego.fijar_mundo(1, Vector3(-4, 0, -9.0))
					_joy_press()
					_joy_drag(Vector2.UP)
					_sub = 3
					_sub_t = 0
				3:
					if _sub_t % 15 == 0:
						_joy_drag(Vector2.UP)
					if _sub_t >= 100:
						_joy_release()
						# atravesar = estar JUSTO detrás del vano de m05;
						# deslizarse hasta un extremo de la fila y rodear
						# un poste es movimiento legítimo en la plaza
						if jug.global_position.z < -12.9 and absf(jug.global_position.x + 4.0) < 1.2:
							_terminar(false, "atravesó la puerta cerrada (pos=%s)" % str(jug.global_position))
							return
						_ruta = [[1, -4.0, -9.0]]
						_paso_ruta = 0
						_sub = 4
						_sub_t = 0
				4:
					# y siempre puede VOLVER caminando al punto de partida:
					# eso es «no quedarse pegado» contra la puerta cerrada
					if _seguir_ruta(0.7):
						_log("puerta cerrada sólida OK: no se atraviesa y Ñiomo se aleja sin pegarse")
						_sub = 0
						_sub_t = 0
						_ir("pausa")
					elif _sub_t > 320:
						_terminar(false, "pegado contra la puerta cerrada: no logró alejarse (pos=%s)" % str(jug.global_position))
						return
		"pausa":
			# v1.1: botón II → el mundo se congela → CONTINUAR reanuda
			_sub_t += 1
			match _sub:
				0:
					_tap(_juego._hud._btn_pausa.get_global_rect().get_center())
					_sub = 1
					_sub_t = 0
				1:
					if _sub_t >= 20:
						if not get_tree().paused or not _juego._hud.en_pausa:
							_terminar(false, "el botón II no pausó el juego")
							return
						_pos_deriva = jug.global_position
						_y0 = _juego._reloj
						_sub = 2
						_sub_t = 0
				2:
					if _sub_t >= 90:
						if jug.global_position.distance_to(_pos_deriva) > 0.01 or _juego._reloj != _y0:
							_terminar(false, "el mundo no quedó congelado en pausa")
							return
						_log("pausa OK: mundo congelado (ni Ñiomo ni el reloj se mueven)")
						var bc := _buscar_boton(_juego._hud, "CONTINUAR")
						if bc == null:
							_terminar(false, "botón CONTINUAR no encontrado en el panel de pausa")
							return
						_tap(bc.get_global_rect().get_center())
						_sub = 3
						_sub_t = 0
				3:
					if _sub_t >= 20:
						if get_tree().paused or _juego._hud.en_pausa:
							_terminar(false, "CONTINUAR no reanudó el juego")
							return
						_log("pausa OK: CONTINUAR reanuda")
						_log("PARTE 1 COMPLETA (la cadena del trol va en autotest2)")
						_terminar(true)
		"trol_caza":
			# acercarse al trol hasta que vea a Ñiomo
			var trol = _juego._troll
			if trol.estado == "persecucion":
				_log("el trol ha visto a Ñiomo y lo persigue")
				_correr(true)
				_ir("trol_huye", [[4, 9.0, -6.0], [4, 12.0, -11.3]])
			else:
				_conducir(trol.global_position + Vector3(0, 0, 2.5), 1.2)
		"trol_huye":
			# si el trol atrapa a Ñiomo, vuelve a la entrada: se reintenta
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
				_ir("espera_llama4")
		"espera_llama4":
			if _toque_activo:
				_joy_release()
			if _juego.llamas >= 4:
				_log("llama de Nieve Alta encendida tras la siesta del trol")
				_terminar(true)
			elif _t > 280:
				_terminar(false, "no se encendió la llama 4")
