extends Node3D
## SONDA DE RENDIMIENTO (v1.2) — coste por mundo en la ruta de render REAL
## (post, glow y sombras ENCENDIDOS, como en el teléfono): nodos, mallas,
## cuerpos, presupuesto de partículas, draw calls, primitivas y tiempos
## de frame/proceso/física (Performance + cronómetro de _process).
## En esta VM el raster es por CPU (llvmpipe): los tiempos absolutos NO
## representan al Redmi; draw calls, primitivas y conteos SÍ, y los
## tiempos sirven como comparación relativa entre mundos/perfiles.
## Uso: [--calidad=FLUIDA|ALTA] (si el juego ya soporta perfiles).

var _juego: Node
var _wid := 0
var _fase := 0
var _frames := 0
var _t_frame := 0.0
var _t_proc := 0.0
var _t_fis := 0.0
var _draws := 0.0
var _prims := 0.0
var _ultimo_tick := 0
var _calidad := ""

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--calidad="):
			_calidad = a.trim_prefix("--calidad=")
	_juego = load("res://escenas/juego.tscn").instantiate()
	_juego.captura_modo = true
	add_child(_juego)
	if _juego.get("red_fps_activa") != null:
		_juego.red_fps_activa = false
	if _calidad != "" and _juego.has_method("aplicar_calidad"):
		_juego.aplicar_calidad(_calidad)
	print("PERF config escala=", get_viewport().scaling_3d_scale,
		" msaa=", get_viewport().msaa_3d, " calidad=", _calidad if _calidad != "" else "(fija)")
	_ultimo_tick = Time.get_ticks_usec()

func _contar(n: Node, acc: Dictionary) -> void:
	acc["nodos"] += 1
	if n is MeshInstance3D:
		acc["mesh"] += 1
	if n is StaticBody3D:
		acc["cuerpos"] += 1
	if n is GPUParticles3D:
		var p := n as GPUParticles3D
		acc["part"] += int(round(float(p.amount) * p.amount_ratio))
		acc["emisores"] += 1
	if n is MultiMeshInstance3D:
		var mm := (n as MultiMeshInstance3D).multimesh
		if mm != null:
			acc["hierba"] += mm.instance_count
	if n is OmniLight3D:
		acc["luces"] += 1
	for h in n.get_children():
		_contar(h, acc)

func _process(delta: float) -> void:
	var ahora := Time.get_ticks_usec()
	if _ultimo_tick > 0:
		_t_frame += float(ahora - _ultimo_tick) / 1000.0
	_ultimo_tick = ahora
	if _wid == 0:
		_fase += 1
		if _fase >= 30:
			_siguiente()
		return
	_frames += 1
	if _frames <= 40:
		return  # asentamiento: partículas y shaders calientan
	_t_proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_t_fis += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	_draws += float(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_prims += float(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	if _frames >= 100:
		_reportar()
		_siguiente()

func _siguiente() -> void:
	_wid += 1
	if _wid > 10:
		print("SONDA_PERF FIN")
		get_tree().quit(0)
		return
	_frames = 0
	_t_frame = 0.0
	_t_proc = 0.0
	_t_fis = 0.0
	_draws = 0.0
	_prims = 0.0
	var def: Dictionary = _juego._defs[_wid]
	_juego.fijar_mundo(_wid, def["spawn"])

func _reportar() -> void:
	var n := float(_frames - 40)
	var acc := {"nodos": 0, "mesh": 0, "cuerpos": 0, "part": 0, "emisores": 0, "hierba": 0, "luces": 0}
	_contar(_juego._raices[_wid], acc)
	print("PERF W%02d %s nodos=%d mesh=%d cuerpos=%d part=%d emisores=%d hierba=%d luces=%d draw=%.0f prims=%.0f frame_ms=%.1f proc_ms=%.2f fis_ms=%.2f" % [
		_wid, _juego._defs[_wid]["nombre"], acc["nodos"], acc["mesh"], acc["cuerpos"],
		acc["part"], acc["emisores"], acc["hierba"], acc["luces"],
		_draws / n, _prims / n, _t_frame / n, _t_proc / n, _t_fis / n])
