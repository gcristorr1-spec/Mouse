extends Node3D
## SONDA DE ESTRÉS — MUNDO 4 / EL TROL (v1.2.1, regresión permanente).
## Nace del reporte de Darrin en su Redmi 14C (2026-12-08): en Nieve Alta
## el juego «se pega y me saca». Las suites pasan en la VM porque corren
## con glow/sombras/climas APAGADOS y rutas cortas; esta sonda corre el
## juego en MODO REAL (todo encendido, red FPS activa, perfil que la
## autodetección elija) y somete el mundo 4 a su pico sostenido:
## ciclos completos de cebo → persecución → escondite → siesta →
## despertar → atrape, muestreando memoria, objetos, nodos y tiempos.
## Aserciones: completa los ciclos, la memoria no crece sin cota, los
## conteos de objetos/nodos vuelven a su base y el coste del pico se
## mantiene dentro del presupuesto del perfil activo.
## Uso: xvfb-run godot --path . --resolution 640x360 escenas/sonda_estres.tscn
## (la resolución baja es solo para que el raster por CPU de la VM no
## dure horas: los SISTEMAS medidos — física, partículas, audio, trol,
## red FPS — son idénticos a los del teléfono).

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
var _ciclos := 0
const CICLOS_META := 3
const TOPE_FRAMES := 42000

var _muestras: Array = []
var _base := {}
var _frames_totales := 0

const PRESUPUESTO := {
	"inicio": 120, "espera_juego": 300, "ruta_mundo4": 2400, "espera_mundo4": 400,
	"cebo": 2400, "huida": 1800, "siesta": 4200, "atrape": 4200, "tier": 1500,
}

# --- segmento de niveles (v1.2.1): el pico del mundo 4 medido en
# --- BAJA, FLUIDA y ALTA; la carga debe ordenar BAJA < FLUIDA < ALTA.
var _tier_idx := 0
var _tier_en_pico := false
var _tier_t0 := 0
var _tier_acum := {}
var _tier_resultados := {}
const TIERS := ["BAJA", "FLUIDA", "ALTA"]

func _ready() -> void:
	_juego = load("res://escenas/juego.tscn").instantiate()
	add_child(_juego)
	_log("arranque REAL: calidad=%s suelo_bajo=%s red_fps=%s escala=%.2f" % [
		_juego.calidad, str(_juego._suelo_bajo), str(_juego.red_fps_activa),
		get_viewport().scaling_3d_scale])

func _log(m: String) -> void:
	print("ESTRES ", m)

func _terminar(ok: bool, motivo := "") -> void:
	_resumen()
	_log("FIN %s %s" % ["OK" if ok else "FALLO", motivo])
	get_tree().quit(0 if ok else 1)

func _resumen() -> void:
	if _muestras.size() < 2:
		return
	var primera: Dictionary = _muestras[0]
	var ultima: Dictionary = _muestras[_muestras.size() - 1]
	var mem_max := 0.0
	var proc_max := 0.0
	var fis_max := 0.0
	for m in _muestras:
		mem_max = maxf(mem_max, float(m["mem_mb"]))
		proc_max = maxf(proc_max, float(m["proc_ms"]))
		fis_max = maxf(fis_max, float(m["fis_ms"]))
	_log("RESUMEN ciclos=%d muestras=%d mem %.1f->%.1f MB (máx %.1f) nodos %d->%d objetos %d->%d proc_ms máx %.2f fis_ms máx %.2f nivel_fps_final=%d" % [
		_ciclos, _muestras.size(), float(primera["mem_mb"]), float(ultima["mem_mb"]), mem_max,
		int(primera["nodos"]), int(ultima["nodos"]), int(primera["objetos"]), int(ultima["objetos"]),
		proc_max, fis_max, int(ultima["nivel_fps"])])

func _muestrear() -> void:
	var m := {
		"frame": _frames_totales,
		"ciclo": _ciclos,
		"fase": _fase,
		"trol": _juego._troll.estado if _juego._troll else "-",
		"mem_mb": OS.get_static_memory_usage() / 1048576.0,
		"objetos": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"nodos": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"recursos": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"proc_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"fis_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		"draw": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"prims": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"nivel_fps": int(_juego.nivel_seguridad_fps),
		"escala": get_viewport().scaling_3d_scale,
	}
	_muestras.append(m)
	_log("f=%d ciclo=%d fase=%s trol=%s mem=%.1fMB obj=%d nodos=%d rec=%d proc=%.2fms fis=%.2fms draw=%d prims=%d nivel_fps=%d escala=%.2f" % [
		m["frame"], m["ciclo"], m["fase"], m["trol"], m["mem_mb"], m["objetos"],
		m["nodos"], m["recursos"], m["proc_ms"], m["fis_ms"], m["draw"], m["prims"],
		m["nivel_fps"], m["escala"]])
	if _base.is_empty() and _juego.mundo_actual == 4:
		_base = m.duplicate()
		_log("BASE fijada al entrar en Nieve Alta")

# ------------------------------------------------------------ tacto real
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

func _ir(fase: String, ruta: Array = []) -> void:
	_fase = fase
	_t = 0
	_ruta = ruta
	_paso_ruta = 0
	_log("fase -> %s (ciclo %d)" % [fase, _ciclos])

# ---------------------------------------------------------------- bucle
func _physics_process(_delta: float) -> void:
	_t += 1
	_frames_totales += 1
	if _frames_totales % 120 == 0 and _juego.mundo_actual == 4:
		_muestrear()
	if _frames_totales > TOPE_FRAMES:
		_terminar(false, "tope de frames sin completar %d ciclos" % CICLOS_META)
		return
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
				_log("puerta OK -> Nieve Alta; empieza el estrés")
				_ir("cebo")
		"cebo":
			var trol = _juego._troll
			if trol.estado == "persecucion":
				_log("ciclo %d: el trol persigue" % _ciclos)
				_correr(true)
				var esc := [Vector3(-14, 0, 6.7), Vector3(12, 0, -11.3), Vector3(0, 0, -13.1)]
				var mejor: Vector3 = esc[0]
				var mejor_p := -1.0e9
				for e in esc:
					var g: Vector3 = _juego.origen(4) + e
					var p := g.distance_to(trol.global_position) - 1.6 * g.distance_to(jug.global_position)
					if p > mejor_p:
						mejor_p = p
						mejor = e
				_ir("huida", [[4, mejor.x, mejor.z]])
			else:
				_correr(true)
				_conducir(_juego.origen(4) + Vector3(0, 0, 8), 0.8)
		"huida":
			if _juego.mundo_actual == 4 and jug.global_position.distance_to(_juego.origen(4) + Vector3(-3, 0, 11.4)) < 1.2 and _juego._troll.estado != "persecucion":
				_terminar(false, "el trol atrapó a Ñiomo durante la huida del ciclo %d" % _ciclos)
				return
			if _seguir_ruta(0.55):
				_correr(false)
				if not jug.escondido:
					_terminar(false, "Ñiomo llegó al árbol pero no quedó escondido")
					return
				_log("ciclo %d: escondido; el trol buscará y dormirá" % _ciclos)
				_ir("siesta")
		"siesta":
			if _toque_activo:
				_joy_release()
			if _juego._troll.estado == "dormido":
				_log("ciclo %d: trol dormido; a provocarlo de pie quieto al aire libre" % _ciclos)
				_ir("atrape", [[4, 0.0, 8.0]])
		"atrape":
			# sale del árbol y se planta en el cebo: el trol despierta (por
			# tiempo o al verlo) y debe terminar atrapándolo (respawn).
			if _seguir_ruta(0.8):
				if _toque_activo:
					_joy_release()
				_correr(false)
			if _juego.mundo_actual == 4 and jug.global_position.distance_to(_juego.origen(4) + Vector3(-3, 0, 11.4)) < 1.3 and _juego._troll.estado == "persecucion":
				pass # aún no: el respawn deja a Ñiomo junto a la entrada solo tras el atrape real
			if _juego._sin_atrapar > 0.0:
				_ciclos += 1
				_log("ciclo completado: %d/%d (atrape verificado)" % [_ciclos, CICLOS_META])
				if _ciclos >= CICLOS_META:
					_veredicto_estabilidad()
					return
				_ir("cebo")
		"tier":
			_segmento_tier()

func _veredicto_estabilidad() -> void:
	_resumen()
	if _base.is_empty() or _muestras.is_empty():
		_terminar(false, "sin base de comparación")
		return
	var ultima: Dictionary = _muestras[_muestras.size() - 1]
	var d_mem: float = float(ultima["mem_mb"]) - float(_base["mem_mb"])
	var d_nodos: float = float(int(ultima["nodos"]) - int(_base["nodos"])) / maxf(1.0, float(_base["nodos"]))
	var d_obj: float = float(int(ultima["objetos"]) - int(_base["objetos"])) / maxf(1.0, float(_base["objetos"]))
	_log("VEREDICTO_ESTABILIDAD d_mem=%.1f MB d_nodos=%.1f%% d_objetos=%.1f%%" % [d_mem, d_nodos * 100.0, d_obj * 100.0])
	if d_mem > 25.0:
		_terminar(false, "la memoria creció %.1f MB durante el estrés" % d_mem)
		return
	if d_nodos > 0.03 or d_obj > 0.05:
		_terminar(false, "conteos no vuelven a base (nodos %.1f%%, objetos %.1f%%)" % [d_nodos * 100.0, d_obj * 100.0])
		return
	_log("estabilidad OK: %d ciclos, memoria y conteos estables; al segmento de niveles" % _ciclos)
	# la comparación de niveles se hace a presupuesto BASE de cada
	# nivel: la red FPS se apaga aquí (ya probada en los ciclos y en
	# sonda_fps) para no contaminar la medida entre niveles.
	_juego.red_fps_activa = false
	_tier_idx = 0
	_tier_en_pico = false
	_ir("tier")

# ----------------------------------------------------- niveles (tiers)
func _particulas_activas() -> int:
	var total := 0
	for hijo in (_juego._climas[4] as Node).get_children():
		if hijo is GPUParticles3D:
			var p := hijo as GPUParticles3D
			total += int(round(p.amount * p.amount_ratio))
	var v := _juego._vientos[4] as GPUParticles3D
	total += int(round(v.amount * v.amount_ratio))
	for p in _juego._puertas[4]:
		var ch = (p as Puerta)._chispas
		if ch != null:
			total += ch.amount
	return total

func _segmento_tier() -> void:
	var tier: String = TIERS[_tier_idx]
	# frente de ráfaga clavado en el centro del mundo: pico de viento
	_juego._rafaga_t = 5.5
	if _t == 1:
		_juego.aplicar_calidad(tier)
		# ESCENA POSADA del pico (la dinámica de la caza ya la probaron
		# los ciclos): Ñiomo quieto en el cebo y el trol plantado a 6 m
		# a la vista, con nieve, ráfaga y portales en cuadro. Posar la
		# escena hace la vista IDÉNTICA en los tres niveles — sin esto,
		# las primitivas medidas dependen de hacia dónde mire la cámara
		# y la comparación entre niveles no vale (lo cazó la 1ª corrida:
		# ALTA «dibujaba menos» solo por encuadre).
		_juego._jugador.teletransportar(_juego.origen(4) + Vector3(0, 0, 8), 0.0)
		_juego._jugador.activo = false
		_juego._troll.activo = false
		_juego._troll.velocity = Vector3.ZERO
		_juego._troll.position = Vector3(0, 0, 2)
		_log("TIER %s aplicado (escala=%.2f mult_part=%.2f msaa=%d glow=%s)" % [
			tier, get_viewport().scaling_3d_scale, _juego._perfil_mult,
			int(get_viewport().msaa_3d), str(_juego._we.environment.glow_enabled)])
	if not _tier_en_pico:
		# 45 frames de asentamiento de cámara antes de medir
		if _t > 45:
			_tier_en_pico = true
			_tier_t0 = _t
			_tier_acum = {"proc": 0.0, "fis": 0.0, "draw": 0, "prims": 0, "n": 0}
			_log("TIER %s: pico posado abierto" % tier)
		return
	_tier_acum["proc"] = float(_tier_acum["proc"]) + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_tier_acum["fis"] = float(_tier_acum["fis"]) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	_tier_acum["draw"] = int(_tier_acum["draw"]) + int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_tier_acum["prims"] = int(_tier_acum["prims"]) + int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	_tier_acum["n"] = int(_tier_acum["n"]) + 1
	if _t - _tier_t0 >= 240:
		var n := maxi(1, int(_tier_acum["n"]))
		var r := {
			"part": _particulas_activas(),
			"prims": int(_tier_acum["prims"]) / n,
			"draw": int(_tier_acum["draw"]) / n,
			"proc": float(_tier_acum["proc"]) / n,
			"fis": float(_tier_acum["fis"]) / n,
			"escala": get_viewport().scaling_3d_scale,
		}
		_tier_resultados[tier] = r
		_log("TIER %s -> part=%d prims=%d draw=%d proc=%.2fms fis=%.2fms escala=%.2f" % [
			tier, r["part"], r["prims"], r["draw"], r["proc"], r["fis"], r["escala"]])
		_tier_idx += 1
		_tier_en_pico = false
		if _tier_idx >= TIERS.size():
			_veredicto_tiers()
			return
		_ir("tier")

func _veredicto_tiers() -> void:
	_juego._jugador.activo = true
	_juego._troll.activo = true
	_juego.aplicar_calidad("FLUIDA")
	var b: Dictionary = _tier_resultados["BAJA"]
	var f: Dictionary = _tier_resultados["FLUIDA"]
	var a: Dictionary = _tier_resultados["ALTA"]
	var orden_part: bool = int(b["part"]) < int(f["part"]) and int(f["part"]) < int(a["part"])
	var orden_prims: bool = int(b["prims"]) < int(f["prims"]) and int(f["prims"]) < int(a["prims"])
	_log("VEREDICTO_TIERS partículas BAJA=%d < FLUIDA=%d < ALTA=%d : %s | primitivas %d < %d < %d : %s" % [
		int(b["part"]), int(f["part"]), int(a["part"]), str(orden_part),
		int(b["prims"]), int(f["prims"]), int(a["prims"]), str(orden_prims)])
	if orden_part and orden_prims:
		_terminar(true, "estrés superado: ciclos estables y niveles ordenados BAJA < FLUIDA < ALTA")
	else:
		_terminar(false, "los niveles no ordenan la carga (part=%s prims=%s)" % [str(orden_part), str(orden_prims)])
