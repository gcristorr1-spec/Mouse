extends Node3D
## DEMO CINEMATOGRÁFICA «a punta de código»: el propio juego se juega
## solo — Ñiomo recorre los 10 mundos, el tren cruza el pueblo, enciende
## llamas, el trol de Nieve Alta lo persigue, se esconde, el trol se
## duerme y la gira cierra con el atardecer que cae sobre la aldea y la
## celebración de luciérnagas. Máquina de segmentos por eventos (no por
## tiempos fijos): cada tramo avanza cuando la acción ocurre de verdad,
## con tope de frames por seguridad. Para --write-movie a 30 fps.

var _juego: Node
var _f := 0
var _seg := -1
var _seg_f := 0
var _fase := 0
var _ruta: Array = []
var _paso := 0
var _progreso := 0.0

# Segmentos: 0 hub+tren · 1 bosque · 2 playa · 3 trol · 4 desierto ·
# 5 montaña · 6 lago · 7 otoño · 8 pradera · 9 acantilado · 10 final
const TOPES := [460, 260, 200, 1000, 170, 170, 170, 170, 170, 170, 380]

func _ready() -> void:
	_juego = load("res://escenas/juego.tscn").instantiate()
	_juego.captura_modo = true
	_juego.progreso_extra = 0.0
	add_child(_juego)

func _ir_a(ruta: Array) -> void:
	_ruta = ruta
	_paso = 0

func _caminar() -> bool:
	## Sigue la ruta actual; true al completarla.
	var jug = _juego._jugador
	if _paso >= _ruta.size():
		jug.entrada = Vector2.ZERO
		return true
	var t: Array = _ruta[_paso]
	var destino: Vector3 = _juego.origen(int(t[0])) + Vector3(float(t[1]), 0, float(t[2]))
	var d := Vector2(destino.x - jug.global_position.x, destino.z - jug.global_position.z)
	if d.length() < 0.55:
		_paso += 1
		if _paso >= _ruta.size():
			jug.entrada = Vector2.ZERO
			return true
	else:
		jug.entrada = d.normalized()
	return false

func _segmento(n: int) -> void:
	_seg = n
	_seg_f = 0
	_fase = 0
	var jug = _juego._jugador
	jug.corriendo = false
	match n:
		0:
			_progreso = 0.0
			_ir_a([[1, 0.0, 10.6]])
		1:
			_ir_a([[1, -3.0, 6.5], [1, -3.0, 4.4], [1, -3.0, 2.2], [1, -3.0, -0.8],
				[1, -1.5, -3.8], [1, 0.0, -6.0], [1, 0.0, -10.8], [1, -16.0, -11.6], [1, -16.0, -12.4],
				[2, -2.0, 6.0], [2, -5.0, -2.8]])
		2:
			_juego.fijar_mundo(3, Vector3(4.0, 0, 0.0))
			_ir_a([[3, 10.0, 4.6]])
		3:
			_juego.fijar_mundo(4, Vector3(-3.0, 0, 11.4))
			_ir_a([[4, 2.0, -2.0]])
		4:
			_juego.fijar_mundo(5, Vector3(-11.0, 0, -3.0))
			_ir_a([[5, -11.0, -6.6]])
		5:
			_juego.fijar_mundo(6, Vector3(0.0, 0, -6.0))
			_ir_a([[6, 0.0, -9.6]])
		6:
			_juego.fijar_mundo(7, Vector3(0.0, 0, 7.6))
			_ir_a([[7, 0.0, 4.6]])
		7:
			_juego.fijar_mundo(8, Vector3(8.0, 0, -1.0))
			_ir_a([[8, 8.0, -4.6]])
		8:
			_juego.fijar_mundo(9, Vector3(0.0, 0, -1.0))
			_ir_a([[9, 0.0, -4.6]])
		9:
			_juego.fijar_mundo(10, Vector3(9.0, 0, 6.0))
			_ir_a([[10, 12.6, 6.0]])
		10:
			_juego.fijar_mundo(1, Vector3(0.0, 0, -6.0))
			_ir_a([[1, 0.0, -9.0]])

func _physics_process(_delta: float) -> void:
	_f += 1
	_seg_f += 1
	if _seg == -1:
		_segmento(0)
		return
	# atardecer del hub: en el tramo 0 cae un poco; en el final, hasta la noche
	if _juego.mundo_actual == 1:
		var obj := _progreso
		if _seg == 0:
			obj = clampf(float(_seg_f) / 460.0, 0.0, 1.0) * 0.3
		elif _seg == 10:
			obj = 0.3 + clampf(float(_seg_f) / 380.0, 0.0, 1.0) * 0.7
		if absf(obj - _progreso) > 0.001:
			_progreso = obj
			_juego.progreso_extra = _progreso
			_juego._ambiente.aplicar(_juego._we, _juego._sol, _juego._defs[1], _progreso)
			_juego._ambiente.set_clima_intensidad(_juego._climas[1], 1.0 - 0.7 * _progreso)
	var fin := false
	match _seg:
		0:
			# el tren cruza mientras Ñiomo mira desde el paso a nivel
			if _seg_f == 100 and _juego._tren:
				_juego._tren._reloj = 0.1
			if _seg_f < 240:
				_caminar()
			elif _fase == 0:
				_fase = 1
				_ir_a([[1, -3.0, 6.5], [1, -3.0, 4.4], [1, -3.0, 2.2], [1, -3.0, -0.8],
					[1, 1.5, -4.0], [1, 3.4, -0.85], [1, 3.4, -2.2]])
			else:
				fin = _caminar() and _juego.llamas >= 1
		1:
			fin = _caminar() and _juego.llamas >= 2
		2:
			fin = _caminar() and _juego.llamas >= 3
		3:
			fin = _seg_trol()
		4, 5, 6, 7, 8, 9:
			fin = _caminar() and _juego.llamas >= _seg + 1
		10:
			_caminar()
			if _seg_f == 120:
				for id in range(1, 11):
					_juego.encender_farol_debug(id)
			fin = _seg_f >= 379
	if _seg_f > int(TOPES[_seg]):
		fin = true
	if fin:
		if _seg >= 10:
			get_tree().quit()
		else:
			_segmento(_seg + 1)

## El trol, por eventos: lo ve → huye al árbol hueco → el trol se rinde
## y se duerme → Ñiomo sale y enciende la llama de Nieve Alta.
func _seg_trol() -> bool:
	var jug = _juego._jugador
	var trol = _juego._troll
	match _fase:
		0:  # acercarse hasta que el trol lo vea
			if trol and trol.estado == "persecucion":
				_fase = 1
				jug.corriendo = true
				_ir_a([[4, 9.0, -6.0], [4, 12.0, -11.3]])
			else:
				_caminar()
		1:  # huida al escondite
			_caminar()
			if jug.escondido:
				_fase = 2
				jug.corriendo = false
				jug.entrada = Vector2.ZERO
			elif _seg_f > 500 and trol and trol.estado == "patrulla":
				_fase = 0  # lo atraparon o lo perdió: reintentar la escena
				_ir_a([[4, 2.0, -2.0]])
		2:  # esperar la siesta
			jug.entrada = Vector2.ZERO
			if trol and trol.estado == "dormido":
				_fase = 3
				_ir_a([[4, 9.0, -5.0], [4, 7.0, -2.0]])
		3:  # salir y encender la llama
			return _caminar() and _juego.llamas >= 4
	return false
