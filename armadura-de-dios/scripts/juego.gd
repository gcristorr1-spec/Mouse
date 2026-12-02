extends Node

var mundo_desbloqueado: int = 1
var mundo_actual: int = 1
var piezas: Dictionary = {"cinturon": false, "coraza": false, "calzado": false, "escudo": false, "yelmo": false}
var monedas: int = 0
var corazones_max: int = 3
var musica_player: AudioStreamPlayer

const RUTA := "user://partida.json"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	musica_player = AudioStreamPlayer.new()
	musica_player.volume_db = -18.0
	add_child(musica_player)
	var s = Util.audio("res://audio/music.wav")
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = s.get_length() * s.mix_rate if s.mix_rate > 0 else 0
	if s != null:
		musica_player.stream = s
		musica_player.play()

func recalcular() -> void:
	corazones_max = 4 if (piezas.get("coraza", false) and piezas.get("yelmo", false)) else 3

func nueva_partida() -> void:
	mundo_desbloqueado = 1
	piezas = {"cinturon": false, "coraza": false, "calzado": false, "escudo": false, "yelmo": false}
	monedas = 0
	recalcular()

func guardar() -> void:
	recalcular()
	var datos := {"mundo_desbloqueado": mundo_desbloqueado, "piezas": piezas, "monedas": monedas}
	var f := FileAccess.open(RUTA, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(datos))
		f.close()

func hay_partida() -> bool:
	return FileAccess.file_exists(RUTA)

func cargar() -> bool:
	if not hay_partida():
		return false
	var f := FileAccess.open(RUTA, FileAccess.READ)
	if f == null:
		return false
	var datos = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(datos) != TYPE_DICTIONARY:
		return false
	mundo_desbloqueado = int(datos.get("mundo_desbloqueado", 1))
	monedas = int(datos.get("monedas", 0))
	var p = datos.get("piezas", {})
	if typeof(p) == TYPE_DICTIONARY:
		for k in piezas.keys():
			piezas[k] = bool(p.get(k, false))
	recalcular()
	return true

func reiniciar_estado() -> void:
	nueva_partida()
	mundo_actual = 1
