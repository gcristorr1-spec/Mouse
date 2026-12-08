extends Node3D
## SONDA DE CRIATURAS (v1.2) — cuervos W5 / ardillas W6 / saltamontes W7.
## Por mundo: (1) estado inicial correcto con la llama apagada (W5 en
## espera oculta; W6/W7 persiguiendo), (2) aparición/persecución real,
## (3) CONTACTO = consecuencia de la casa: Ñiomo vuelve a la ENTRADA de
## su mundo sin perder llamas, (4) al encender la llama por la ruta real
## (_interactuar) la bandada se dispersa (W5, para siempre) o se calma
## en sus hogares (W6/W7) y YA NO captura, (5) al reentrar al mundo con
## la llama encendida el estado nace «fuera»/«calmo».
## Uso: xvfb-run godot --path . escenas/sonda_criaturas.tscn

var _juego: Node
var _jug: CharacterBody3D
var _pasos: Array = []
var _i := -1
var _t := 0
var _fallos := 0
var _ctx := {}

func _ready() -> void:
	_juego = load("res://escenas/juego.tscn").instantiate()
	_juego.captura_modo = true
	add_child(_juego)
	_juego.estado = "JUEGO"
	_jug = _juego._jugador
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
	for wid in [5, 6, 7]:
		_pasos.append({"k": "inicial", "wid": wid})
		_pasos.append({"k": "contacto", "wid": wid})
		_pasos.append({"k": "llama", "wid": wid})
		_pasos.append({"k": "calma", "wid": wid})
		_pasos.append({"k": "reentrada", "wid": wid})
	print("CRIATURAS pasos=", _pasos.size())

func _veredicto(wid: int, texto: String, ok: bool) -> void:
	if not ok:
		_fallos += 1
	print("CRIATURAS W%02d %s %s" % [wid, "OK  " if ok else "FALLO", texto])

func _h(wid: int) -> Hostigadores:
	return _juego._hostigadores[wid] as Hostigadores

func _local() -> Vector3:
	return _jug.global_position - _juego.origen(_juego.mundo_actual)

var _ticks := 0

func _physics_process(_delta: float) -> void:
	_ticks += 1
	if _ticks > 30000:
		print("SONDA_CRIATURAS FIN watchdog")
		get_tree().quit(2)
		return
	if _i < 0:
		_i = 0
		_t = 0
		return
	if _i >= _pasos.size():
		return
	var p: Dictionary = _pasos[_i]
	var wid: int = p["wid"]
	_t += 1
	match p["k"]:
		"inicial":
			if _t == 1:
				_juego.fijar_mundo(wid, _juego._defs[wid]["spawn"])
			elif _t >= 20:
				var h := _h(wid)
				if wid == 5:
					_veredicto(wid, "cuervos en espera y ocultos con la llama apagada",
						h.estado == "espera" and not _alguno_visible(h))
					h.forzar_aparicion()
					_veredicto(wid, "cuervos aparecen al forzar el temporizador",
						h.estado == "persigue" and _alguno_visible(h))
				else:
					_veredicto(wid, "bandada persigue desde la entrada (estado=%s)" % h.estado,
						h.estado == "persigue" and _alguno_visible(h))
				_avanzar()
		"contacto":
			if _t == 1:
				var h := _h(wid)
				if wid == 5 and h.estado != "persigue":
					h.forzar_aparicion()
				_ctx["llamas0"] = _juego.llamas
				# Ñiomo se planta en el centro de la bandada: el contacto
				# debe llegar solo, por la persecución real de los bichos.
				var c: Vector3 = h.centro()
				_jug.teletransportar(_juego.origen(wid) + c + Vector3(0.3, 0, 0.3), 0.0)
			elif _t >= 30:
				var spawn: Vector3 = _juego._defs[wid]["spawn"]
				if _local().distance_to(spawn) < 1.6:
					_veredicto(wid, "contacto: Ñiomo vuelve a la entrada sin perder llamas",
						_juego.llamas == int(_ctx["llamas0"]))
					_avanzar()
				elif _t >= 420:
					_veredicto(wid, "contacto: la bandada NO alcanzó a Ñiomo en 7 s", false)
					_avanzar()
		"llama":
			if _t == 1:
				var fl: Vector3 = _juego._defs[wid]["farol"]
				_juego.fijar_mundo(wid, fl + Vector3(0.85, 0, 0))
			elif _t == 30:
				_juego._interactuar()
			elif _t >= 45:
				var h := _h(wid)
				_veredicto(wid, "llama encendida por ACCIÓN", bool(_juego._faroles[wid]["encendido"]))
				if wid == 5:
					_veredicto(wid, "cuervos se dispersan al encender la luz (estado=%s)" % h.estado,
						h.estado == "dispersa" or h.estado == "fuera")
				else:
					_veredicto(wid, "la bandada se calma al encender la luz (estado=%s)" % h.estado,
						h.estado == "calmo")
				_avanzar()
		"calma":
			if _t == 1:
				var h := _h(wid)
				# Ñiomo se planta donde está un bicho: ya no debe pasar nada
				# (en W5 la bandada ya no existe: punto fijo en el suelo)
				var c: Vector3 = h.centro()
				if wid == 5:
					c = (_juego._defs[wid]["spawn"] as Vector3) + Vector3(2, 0, 2)
				_ctx["pos"] = c + Vector3(0.2, 0, 0.2)
				_jug.teletransportar(_juego.origen(wid) + (_ctx["pos"] as Vector3), 0.0)
			elif _t >= 200:
				var h := _h(wid)
				var quieto: bool = _local().distance_to(_ctx["pos"]) < 0.8
				if wid == 5:
					_veredicto(wid, "cuervos fuera para siempre (estado=%s, invisibles)" % h.estado,
						h.estado == "fuera" and not _alguno_visible(h) and quieto)
				else:
					_veredicto(wid, "calmos: sin captura y de vuelta en sus hogares",
						h.estado == "calmo" and quieto and _en_hogares(h))
				_avanzar()
		"reentrada":
			if _t == 1:
				_juego.fijar_mundo(wid, _juego._defs[wid]["spawn"])
			elif _t >= 25:
				var h := _h(wid)
				if wid == 5:
					_veredicto(wid, "reentrada con luz: cuervos fuera", h.estado == "fuera")
				else:
					_veredicto(wid, "reentrada con luz: bandada calma", h.estado == "calmo")
				_avanzar()

func _alguno_visible(h: Hostigadores) -> bool:
	for b in h._bichos:
		if (b["sp"] as Sprite3D).visible:
			return true
	return false

func _en_hogares(h: Hostigadores) -> bool:
	var cerca := 0
	for b in h._bichos:
		var sp := b["sp"] as Sprite3D
		if sp.position.distance_to(b["hogar"]) < 0.9:
			cerca += 1
	return cerca >= int(ceil(h._bichos.size() * 0.6))

func _avanzar() -> void:
	_i += 1
	_t = 0
	if _i >= _pasos.size():
		print("SONDA_CRIATURAS FIN fallos=", _fallos)
		get_tree().quit(1 if _fallos > 0 else 0)
