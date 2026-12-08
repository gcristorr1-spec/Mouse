extends Node3D
## Arnés de captura: instancia el juego en modo captura y guarda un PNG.
## Args de usuario: --mundo=N --x=F --z=F --progreso=F --luz=0/1 --salida=RUTA

var _juego: Node
var _frames := 0
var _salida := ""
var _hecho := false

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var cfg := {"mundo": 1, "x": 0.0, "z": 6.0, "progreso": -1.0, "luz": 0}
	var calidad := ""
	for a in args:
		if a.begins_with("--"):
			var par := a.trim_prefix("--").split("=")
			if par.size() == 2:
				if par[0] == "salida":
					_salida = par[1]
				elif par[0] == "calidad":
					calidad = par[1]
				elif cfg.has(par[0]):
					cfg[par[0]] = par[1].to_float()
	_juego = load("res://escenas/juego.tscn").instantiate()
	_juego.captura_modo = true
	if cfg["progreso"] >= 0.0:
		_juego.progreso_extra = cfg["progreso"]
	add_child(_juego)
	if calidad != "" and _juego.has_method("aplicar_calidad"):
		_juego.aplicar_calidad(calidad)
	_juego.fijar_mundo(int(cfg["mundo"]), Vector3(cfg["x"], 0.1, cfg["z"]))
	if int(cfg["luz"]) == 1:
		_juego.encender_farol_debug(int(cfg["mundo"]))

func _process(_delta: float) -> void:
	_frames += 1
	if _frames >= 55 and not _hecho:
		_hecho = true
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if _salida != "":
			img.save_png(_salida)
			print("CAPTURA_OK ", _salida, " ", img.get_size())
		get_tree().quit()
