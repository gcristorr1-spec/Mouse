extends Node3D
## SONDA DE ATASCOS (diagnóstico v1.1) — empuja a Ñiomo contra cada tipo de
## colisionador (casa, esquina, tronco, valla, pilar de puerta, baranda y
## costura del puente, orilla, borde del mundo, farol, muro bajo, arbusto,
## árbol hueco, montículo, muñeco, palmera) y comprueba que SIEMPRE responde
## a una dirección libre: si empuja hacia lo libre y apenas se mueve, está
## PEGADO. Conduce por `jugador.entrada` (diagnóstico; la prueba oficial de
## la suite usa la ruta táctil real).

var _juego: Node
var _jug: Node
var _casos: Array = []
var _i := -1
var _fase := 0
var _t := 0
var _pos_a := Vector3.ZERO
var _pos_b := Vector3.ZERO
var _fallos := 0

# [mundo, pos_local, entrada_empuje, entrada_libre, nombre]
func _definir_casos() -> void:
	_casos = [
		[1, Vector3(-6.5, 0, -5.0), Vector2(0, -1), Vector2(-1, 0), "casa frente (hub)"],
		[1, Vector3(-3.4, 0, -6.2), Vector2(-0.7, -0.7), Vector2(0.7, 0.7), "casa esquina NE (hub)"],
		[1, Vector3(-19.0, 0, -0.6), Vector2(0, -1), Vector2(1, 0), "tronco frondoso (hub)"],
		[1, Vector3(16.8, 0, 11.2), Vector2(0.45, 0.89), Vector2(-1, 0), "valla (hub)"],
		[1, Vector3(-17.05, 0, -11.2), Vector2(0, -1), Vector2(0, 1), "pilar puerta m2 (hub)"],
		[1, Vector3(-4.35, 0, 5.2), Vector2(0, -1), Vector2(0, 1), "orilla+baranda puente (hub)"],
		[1, Vector3(-3.0, 0, 5.4), Vector2(0, -1), Vector2(0.3, 1), "cruce puente carril centro (hub)"],
		[1, Vector3(-3.0, 0, -0.6), Vector2(0, 1), Vector2(-0.3, -1), "cruce puente bajada (hub)"],
		[1, Vector3(3.4, 0, -2.2), Vector2(0, -1), Vector2(1, 0), "poste del farol (hub)"],
		[1, Vector3(-9.5, 0, -3.6), Vector2(0, -1), Vector2(1, 0), "muro bajo plaza (hub)"],
		[1, Vector3(8.6, 0, 1.8), Vector2(0, -1), Vector2(-1, 0), "arbusto esfera (hub)"],
		[1, Vector3(-20.6, 0, -14.6), Vector2(-0.7, -0.7), Vector2(0.7, 0.7), "esquina borde mundo (hub)"],
		[1, Vector3(2.4, 0, 11.6), Vector2(0, 1), Vector2(-1, 0), "poste cruce tren (hub)"],
		[4, Vector3(-14.0, 0, 7.6), Vector2(0, -1), Vector2(1, 0), "árbol hueco tronco (nieve)"],
		[4, Vector3(-16.0, 0, 0.6), Vector2(0, -1), Vector2(1, 0), "montículo nieve (nieve)"],
		[4, Vector3(2.5, 0, 4.4), Vector2(0, -1), Vector2(-1, 0), "muñeco de nieve (nieve)"],
		[4, Vector3(-9.0, 0, -5.4), Vector2(0, -1), Vector2(1, 0), "cabaña frente (nieve)"],
		[3, Vector3(-14.0, 0, -9.6), Vector2(-0.3, -1), Vector2(1, 0), "pilar puerta hub (playa)"],
	]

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
	_definir_casos()

func _siguiente() -> void:
	_i += 1
	if _i >= _casos.size():
		print("SONDA FIN fallos=", _fallos)
		get_tree().quit(1 if _fallos > 0 else 0)
		return
	var c: Array = _casos[_i]
	_juego.fijar_mundo(int(c[0]), c[1])
	_fase = 0
	_t = 0

func _physics_process(_delta: float) -> void:
	if _i < 0:
		_siguiente()
		return
	_t += 1
	var c: Array = _casos[_i]
	match _fase:
		0:  # estabilizar tras el teletransporte
			_jug.entrada = Vector2.ZERO
			if _t >= 12:
				_fase = 1
				_t = 0
		1:  # empuje contra el obstáculo
			_jug.entrada = (c[2] as Vector2).normalized()
			if _t >= 45:
				_pos_a = _jug.global_position
				_fase = 2
				_t = 0
		2:  # empuje hacia lo libre: DEBE moverse
			_jug.entrada = (c[3] as Vector2).normalized()
			if _t >= 45:
				_pos_b = _jug.global_position
				var d := Vector2(_pos_b.x - _pos_a.x, _pos_b.z - _pos_a.z).length()
				var ok := d >= 0.5
				if not ok:
					_fallos += 1
				print("SONDA ", "OK  " if ok else "PEGADO ", c[4],
					" avance_libre=", snappedf(d, 0.01),
					" pos=", _pos_b)
				_jug.entrada = Vector2.ZERO
				_siguiente()
