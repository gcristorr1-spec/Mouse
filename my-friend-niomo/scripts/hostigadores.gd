class_name Hostigadores
extends Node3D
## Sistema ÚNICO de hostigadores (v1.2) — una bandada de sprites bajo
## UN solo controlador, parametrizada por mundo:
##   W5 cuervos      «vuelo»:  aparecen por temporizador y vuelan a por
##                             Ñiomo mientras la llama esté apagada.
##   W6 ardillas     «correr»: viven en sus hogares y corren a por él.
##   W7 saltamontes  «saltos»:  lo persiguen a saltitos.
## Tono de la casa (como el trol): sin violencia ni daño — si un bicho
## toca a Ñiomo, el juego aplica susto + vuelta a la entrada del mundo
## sin perder progreso (señal «atrapado»). Al encenderse la llama de su
## mundo, la bandada se dispersa (vuelo) o se calma en sus hogares
## (correr/saltos) PARA SIEMPRE. Velocidades pensadas para presionar a
## quien se entretiene, nunca para castigar a quien camina a su misión:
## las de tierra van justo por debajo del paso de Ñiomo (3,6 m/s) y los
## cuervos dan 25-35 s de margen antes de aparecer.
## Coste (presupuesto del dispositivo suelo, Tecno Spark Go 2023):
## N Sprite3D + 1 reproductor de sonido; cero cuerpos físicos.

signal atrapado

var modo := "correr"          # vuelo | correr | saltos
var jugador: CharacterBody3D = null
var activo := true            # las sondas lo apagan para medir en paz
var estado := "inactivo"      # inactivo|espera|persigue|reagrupe|calmo|dispersa|fuera
var velocidad := 3.4
var radio_captura := 0.6
var periodo_aparicion := Vector2(25.0, 35.0)   # solo «vuelo»

var _bichos: Array = []       # {sp, desfase, hogar, pos_hogar...}
var _t := 0.0
var _estado_t := 0.0
var _espera := 0.0
var _flap_t := 0.0
var _frame := false
var _audio: AudioStreamPlayer3D = null
var _sonido_t := 3.0
var _rng := RandomNumberGenerator.new()

func configurar(p_modo: String, n: int, tex_a: String, tex_b: String,
		escala: float, vel: float, radio: float, hogares: Array,
		sonido: String, vol_db: float) -> void:
	modo = p_modo
	velocidad = vel
	radio_captura = radio
	_rng.randomize()
	var ta: Texture2D = load(tex_a)
	var tb: Texture2D = load(tex_b)
	for i in n:
		var sp := Sprite3D.new()
		sp.texture = ta
		sp.pixel_size = escala
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(sp)
		var hogar: Vector3 = hogares[i % hogares.size()]
		sp.position = hogar
		sp.visible = modo != "vuelo"
		_bichos.append({"sp": sp, "ta": ta, "tb": tb,
			"desfase": _rng.randf_range(0.0, TAU), "hogar": hogar,
			"pausa": _rng.randf_range(0.1, 0.5), "aire": -1.0,
			"desde": hogar, "hacia": hogar})
	if sonido != "":
		_audio = AudioStreamPlayer3D.new()
		_audio.stream = load(sonido)
		_audio.volume_db = vol_db
		_audio.max_distance = 20.0
		add_child(_audio)
	estado = "inactivo"

## El juego lo llama al entrar en el mundo. lit = llama ya encendida.
func al_activar(lit: bool) -> void:
	_estado_t = 0.0
	if lit:
		if modo == "vuelo":
			estado = "fuera"
			_ocultar()
		else:
			estado = "calmo"
	else:
		if modo == "vuelo":
			estado = "espera"
			_espera = _rng.randf_range(periodo_aparicion.x, periodo_aparicion.y)
			_ocultar()
		else:
			estado = "persigue"
			_a_hogares()

func reiniciar() -> void:
	if estado == "fuera" or estado == "calmo":
		return
	al_activar(false)

## La llama se encendió: los cuervos se van para siempre.
func dispersar() -> void:
	if modo == "vuelo":
		if estado != "fuera":
			estado = "dispersa"
			_estado_t = 0.0
			for b in _bichos:
				(b["sp"] as Sprite3D).visible = true
	else:
		calmar()

## La llama se encendió: ardillas y saltamontes se calman en casa.
func calmar() -> void:
	if modo == "vuelo":
		dispersar()
		return
	estado = "calmo"
	_estado_t = 0.0

## Gancho para las sondas: aparición inmediata de los cuervos.
func forzar_aparicion() -> void:
	if modo == "vuelo" and estado == "espera" and jugador != null:
		_aparecer()

func centro() -> Vector3:
	if _bichos.is_empty():
		return Vector3.ZERO
	var c := Vector3.ZERO
	for b in _bichos:
		c += (b["sp"] as Sprite3D).position
	return c / float(_bichos.size())

func _ocultar() -> void:
	for b in _bichos:
		(b["sp"] as Sprite3D).visible = false

func _a_hogares() -> void:
	for b in _bichos:
		(b["sp"] as Sprite3D).position = b["hogar"]
		(b["sp"] as Sprite3D).visible = true

func _aparecer() -> void:
	var pj := to_local(jugador.global_position)
	var entrada := Vector3(20.5, 3.1, clampf(pj.z, -12.0, 12.0))
	for b in _bichos:
		var sp := b["sp"] as Sprite3D
		sp.position = entrada + Vector3(_rng.randf_range(-1.5, 1.5),
			_rng.randf_range(-0.4, 0.6), _rng.randf_range(-1.5, 1.5))
		sp.visible = true
	estado = "persigue"
	_estado_t = 0.0
	_sonido_t = 0.0

func _physics_process(delta: float) -> void:
	if not activo or jugador == null:
		return
	_t += delta
	_estado_t += delta
	var pj := to_local(jugador.global_position)
	match estado:
		"espera":
			_espera -= delta
			if _espera <= 0.0:
				_aparecer()
		"persigue":
			_perseguir(delta, pj)
		"reagrupe":
			if modo == "vuelo":
				for b in _bichos:
					var sp := b["sp"] as Sprite3D
					sp.position += Vector3(0.6, 2.2, 0.0) * delta
			else:
				_volver(delta, velocidad * 0.9)
			if _estado_t >= 1.5:
				if modo == "vuelo":
					_ocultar()
					estado = "espera"
					_espera = _rng.randf_range(periodo_aparicion.x, periodo_aparicion.y)
				else:
					estado = "persigue"
				_estado_t = 0.0
		"dispersa":
			for b in _bichos:
				var sp := b["sp"] as Sprite3D
				sp.position += Vector3(sin(float(b["desfase"])) * 1.5, 3.2,
					cos(float(b["desfase"])) * 1.5) * delta
				var m := sp.modulate
				m.a = maxf(0.0, 1.0 - _estado_t / 1.6)
				sp.modulate = m
			if _estado_t >= 1.7:
				_ocultar()
				estado = "fuera"
		"calmo":
			_volver(delta, velocidad * 0.55)
	# aleteo / frames de carrera
	_flap_t += delta
	var periodo := 0.16 if modo == "vuelo" else 0.11
	if _flap_t >= periodo and (estado == "persigue" or estado == "dispersa"):
		_flap_t = 0.0
		_frame = not _frame
		for b in _bichos:
			var sp := b["sp"] as Sprite3D
			if modo == "saltos":
				sp.texture = b["tb"] if float(b["aire"]) >= 0.0 else b["ta"]
			else:
				sp.texture = b["tb"] if _frame else b["ta"]
	# sonido posicional en el centro de la bandada
	if _audio != null:
		_audio.position = centro() + Vector3(0, 0.5, 0)
		_sonido_t -= delta
		if estado == "persigue" and _sonido_t <= 0.0:
			_sonido_t = 4.5
			_audio.play()

func _perseguir(delta: float, pj: Vector3) -> void:
	var atrapado_alguno := false
	for b in _bichos:
		var sp := b["sp"] as Sprite3D
		var desfase := float(b["desfase"])
		match modo:
			"vuelo":
				# anillo de acoso a 0,5 m: DENTRO del radio de captura
				# (0,6) — con 1,05 los cuervos orbitaban sin tocar jamás
				var anillo := Vector3(cos(desfase + _t * 0.7), 0, sin(desfase + _t * 0.7)) * 0.5
				var objetivo := pj + anillo + Vector3(0, 0.85 + sin(_t * 3.0 + desfase) * 0.45, 0)
				var d := objetivo - sp.position
				if d.length() > 0.05:
					sp.position += d.normalized() * minf(velocidad * delta, d.length())
					sp.flip_h = d.x < 0.0
				if Vector2(sp.position.x - pj.x, sp.position.z - pj.z).length() < radio_captura \
						and absf(sp.position.y - (pj.y + 0.55)) < 1.25:
					atrapado_alguno = true
			"correr":
				var anillo := Vector3(cos(desfase), 0, sin(desfase)) * 0.55
				var objetivo := pj + anillo
				var d := objetivo - sp.position
				d.y = 0.0
				if d.length() > 0.05:
					var paso := d.normalized() * minf(velocidad * delta, d.length())
					sp.position += paso
					sp.flip_h = paso.x < 0.0
				sp.position.y = 0.04 + absf(sin(_t * 13.0 + desfase)) * 0.05
				if Vector2(sp.position.x - pj.x, sp.position.z - pj.z).length() < radio_captura:
					atrapado_alguno = true
			"saltos":
				if float(b["aire"]) >= 0.0:
					var ta := float(b["aire"]) + delta / 0.34
					if ta >= 1.0:
						sp.position = b["hacia"]
						sp.position.y = 0.03
						b["aire"] = -1.0
						b["pausa"] = _rng.randf_range(0.3, 0.55)
					else:
						b["aire"] = ta
						var p: Vector3 = (b["desde"] as Vector3).lerp(b["hacia"] as Vector3, ta)
						p.y = 0.03 + sin(ta * PI) * 0.5
						sp.position = p
				else:
					b["pausa"] = float(b["pausa"]) - delta
					if float(b["pausa"]) <= 0.0:
						var d := pj - sp.position
						d.y = 0.0
						var dist := d.length()
						if dist > 0.05:
							sp.flip_h = d.x < 0.0
							var salto := minf(1.15, dist)
							b["desde"] = sp.position
							var destino: Vector3 = sp.position + d.normalized() * salto
							destino.x = clampf(destino.x, -21.0, 21.0)
							destino.z = clampf(destino.z, -15.0, 15.0)
							b["hacia"] = destino
							b["aire"] = 0.0
				if Vector2(sp.position.x - pj.x, sp.position.z - pj.z).length() < radio_captura:
					atrapado_alguno = true
	if atrapado_alguno and _estado_t > 1.2:
		estado = "reagrupe"
		_estado_t = 0.0
		atrapado.emit()

func _volver(delta: float, vel: float) -> void:
	for b in _bichos:
		var sp := b["sp"] as Sprite3D
		var hogar: Vector3 = b["hogar"]
		var d := hogar - sp.position
		d.y = 0.0
		if d.length() > 0.08:
			sp.position += d.normalized() * minf(vel * delta, d.length())
			sp.flip_h = d.x < 0.0
		sp.position.y = (hogar as Vector3).y + (0.03 if modo != "vuelo" else 0.0)
