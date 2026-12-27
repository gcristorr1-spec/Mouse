extends CharacterBody3D
## El jugador de FOBIA: PRIMERA PERSONA. Se mueve con la palanca de la
## casa (izquierda) y mira arrastrando en la mitad derecha — el esquema
## que Darrin ya maneja. Lleva la resortera y el palo como viewmodels,
## y la linterna del móvil en la cámara.

const SENS := 0.0032
const VEL := 3.1
const GRAVEDAD := 18.0

var activo := false  # solo se controla en estado JUEGO
var sentado := true  # el despertar: empieza en el asiento
var pitch := 0.0
var _balanceo := 0.0

var cabeza: Camera3D
var linterna: SpotLight3D
var resortera: Node3D
var palo: Node3D
var _palo_t := -1.0  # <0 quieto; 0..1 animación del golpe

# Deslizamiento asistido (patrón R15 de Jeshua, ver _deslizar_asistido):
# rodeo fijado mientras rodea un obstáculo en un sentido.
var _seguir_dir := Vector3.ZERO
var _seguir_entrada := Vector2.ZERO
var _seguir_t := 0.0
var depurar := false  # traza del asistido (la enciende la sonda)
var asistido_activo := true  # interruptor A/B del asistido (sondas)
var depurar_sin_gravedad := false  # sonda: velocity.y=0 en suelo (prueba H2 de Gemini)

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	# CONFIGURACIÓN DE REFERENCIA GLM-5.4 (reconstrucción desde cero
	# del 2026-12-09, orden de Darrin — REGRESION.md R-F7): sustituye al
	# parche anterior (cilindro r=0,32 + safe_margin 0,02). El
	# deslizamiento asistido se mantiene como red de seguridad: solo
	# actúa si el avance real muere contra una pared.
	safe_margin = 0.001
	max_slides = 6
	wall_min_slide_angle = 0.0
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.1
	floor_stop_on_slope = true
	slide_on_ceiling = false
	var col := CollisionShape3D.new()
	col.name = "Col"
	# CÁPSULA r=0,3 h=1,8 con la base exactamente en el suelo (centro
	# a 0,9): la forma que pide el plano de referencia.
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3
	capsula.height = 1.8
	col.shape = capsula
	col.position.y = 0.9
	add_child(col)
	cabeza = Camera3D.new()
	cabeza.name = "Cabeza"
	cabeza.position = Vector3(0, 1.12, 0)
	cabeza.fov = 72.0
	add_child(cabeza)
	linterna = SpotLight3D.new()
	linterna.name = "LinternaMovil"
	linterna.light_color = Color(0.92, 0.95, 1.0)
	linterna.light_energy = 0.0
	linterna.spot_range = 11.0
	linterna.spot_angle = 34.0
	linterna.shadow_enabled = false
	cabeza.add_child(linterna)
	_construir_viewmodels()

func _construir_viewmodels() -> void:
	var mat_madera := StandardMaterial3D.new()
	mat_madera.albedo_color = Color(0.36, 0.24, 0.13)
	mat_madera.roughness = 0.9
	var mat_liga := StandardMaterial3D.new()
	mat_liga.albedo_color = Color(0.55, 0.12, 0.10)
	# --- resortera (horquilla en Y) abajo a la derecha
	resortera = Node3D.new()
	resortera.position = Vector3(0.34, -0.34, -0.62)
	resortera.rotation_degrees = Vector3(-8, -6, 0)
	var mango := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.top_radius = 0.016; mm.bottom_radius = 0.02; mm.height = 0.16
	mango.mesh = mm
	mango.position.y = -0.06
	mango.material_override = mat_madera
	resortera.add_child(mango)
	for lado in [-1.0, 1.0]:
		var brazo := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.011; bm.bottom_radius = 0.013; bm.height = 0.13
		brazo.mesh = bm
		brazo.position = Vector3(0.045 * lado, 0.05, 0)
		brazo.rotation_degrees.z = -14.0 * lado
		brazo.material_override = mat_madera
		resortera.add_child(brazo)
		var liga := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.012, 0.012, 0.10)
		liga.mesh = lm
		liga.position = Vector3(0.062 * lado, 0.115, 0.045)
		liga.rotation_degrees.y = 90.0 * lado * 0.35
		liga.material_override = mat_liga
		resortera.add_child(liga)
	cabeza.add_child(resortera)
	# --- palo roto abajo a la izquierda (aparece al golpear)
	palo = Node3D.new()
	palo.position = Vector3(-0.38, -0.42, -0.55)
	palo.rotation_degrees = Vector3(20, 12, -24)
	var palo_m := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.017; pm.bottom_radius = 0.023; pm.height = 0.52
	palo_m.mesh = pm
	palo_m.material_override = mat_madera
	palo.add_child(palo_m)
	palo.visible = false
	cabeza.add_child(palo)

## Un intento de avance del deslizamiento asistido: aplica la velocidad
## horizontal dada (sin tocar la vertical), se mueve y devuelve true si
## el desplazamiento real fue al menos la mitad del paso intentado.
func _intentar(vel: Vector3, delta: float) -> bool:
	var antes := global_position
	velocity.x = vel.x
	velocity.z = vel.z
	move_and_slide()
	var desp := Vector2(global_position.x - antes.x, global_position.z - antes.z).length()
	var ok := desp >= vel.length() * delta * 0.5
	if depurar:
		print("    INTENTO vel=%s desp=%.4f umbral=%.4f ok=%s pos=%s" % [str(vel), desp, vel.length() * delta * 0.5, ok, str(global_position)])
	return ok

## DESLIZAMIENTO ASISTIDO (corrección del atasco del vagón 1, cazado por
## la sonda del rescate — patrón R15 de Jeshua): GodotPhysics ANULA el
## avance tangencial cuando se empuja una pared casi de frente con una
## componente lateral pequeña: medido contra el frente del banco del
## vagón 1, con velocidad deseada (0,37, -3,08) la velocidad real era
## (0, -0,35) y la posición quedaba IDÉNTICA durante segundos — el
## jugador se clavaba sin estar en ninguna esquina. Si el jugador quiere
## moverse, hay pared y el avance real murió, se reaplica la componente
## tangencial de la velocidad deseada — exactamente el deslizamiento
## que el motor se comió.
## ¿Sigue vigente el rodeo fijado? Se suelta si el jugador cambia de
## rumbo (la entrada ya no acompaña) o tras 4 s de rodeo.
func _rodeo_vigente(valor: Vector2, delta: float) -> bool:
	_seguir_t += delta
	return _seguir_t <= 4.0 and valor.dot(_seguir_entrada) >= 0.3

func _deslizar_asistido(deseada: Vector3, valor: Vector2, delta: float) -> void:
	if not is_on_wall():
		return
	var real := get_real_velocity()
	real.y = 0.0
	if depurar:
		print("  ASISTIDO deseada=%s real=%s pos=%s" % [str(deseada), str(real), str(global_position)])
	if real.length() >= deseada.length() * 0.4:
		return
	# Se prueban las tangentes de TODOS los contactos del frame, no solo
	# la de get_wall_normal(): en una esquina (dos obstáculos en V) la
	# tangente de un contacto apunta contra el otro; la del segundo
	# contacto es la que saca al cuerpo.
	var normales: Array[Vector3] = []
	for i in get_slide_collision_count():
		var nn := get_slide_collision(i).get_normal()
		nn.y = 0.0
		if nn.length() > 0.5:
			nn = nn.normalized()
			if not normales.has(nn):
				normales.append(nn)
	if normales.is_empty():
		var wn := get_wall_normal()
		wn.y = 0.0
		if wn.length() > 0.5:
			normales.append(wn.normalized())
	# El RODEO FIJADO ya no vive aquí: lo gobierna la dirección en
	# _physics_process (la dirección fijada manda mientras se rodea).
	# Aquí solo se BUSCA la salida cuando el avance normal murió.
	var liberado := false
	# 1) Tangentes proyectadas de cada contacto.
	if not liberado:
		for n: Vector3 in normales:
			var tang: Vector3 = deseada - n * deseada.dot(n)
			if tang.length() < 0.05:
				continue
			if _intentar(tang, delta):
				_seguir_dir = tang.normalized()
				_seguir_entrada = valor
				_seguir_t = 0.0
				liberado = true
				break
	# 2) ESQUINA MUERTA: si la dirección deseada apunta casi exacta
	# contra la esquina de un cuerpo, su tangente es ~cero y ninguna
	# tangente libera. Como hace un jugador con la palanca, se gira la
	# dirección (±45°, ±90°) buscando avance real. OJO (medido en la
	# sonda del rescate): el giro CRUDO también muere — su componente
	# normal vuelve a disparar la anulación dentro del propio intento;
	# hay que intentar el giro PROYECTADO sobre el plano de cada
	# contacto (sin componente normal: deslizamiento puro).
	if not liberado:
		for ang in [0.7, -0.7, 1.5, -1.5]:
			var giro: Vector3 = deseada.rotated(Vector3.UP, ang)
			if _intentar(giro, delta):
				_fijar_rodeo(giro, valor)
				liberado = true
				break
			for n: Vector3 in normales:
				var cand: Vector3 = giro - n * giro.dot(n)
				if cand.length() < 0.05:
					continue
				cand = cand.normalized() * deseada.length()
				if _intentar(cand, delta):
					_fijar_rodeo(cand, valor)
					liberado = true
					break
			if liberado:
				break

## Fija el rodeo en la dirección que SÍ desplazó (incluidos los giros de
## la esquina muerta): sin fijarlos, la tangente pequeña del frame
## siguiente volvía a fijar el rodeo CONTRA la pared y el cuerpo
## oscilaba en una banda de 4 cm sin salir de la esquina (medido en la
## sonda del rescate, caso C: x entre 1,023 y 1,067 para siempre).
func _fijar_rodeo(dir: Vector3, valor: Vector2) -> void:
	var d := dir
	d.y = 0.0
	if d.length() > 0.05:
		_seguir_dir = d.normalized()
		_seguir_entrada = valor
		_seguir_t = 0.0

func mirar(rel: Vector2) -> void:
	rotation.y -= rel.x * SENS
	pitch = clampf(pitch - rel.y * SENS, -1.35, 1.35)
	cabeza.rotation.x = pitch

func altura_ojos() -> float:
	return 1.12 if sentado else 1.62

func _physics_process(delta: float) -> void:
	# altura de ojos (sentado → de pie)
	var objetivo_y := altura_ojos()
	cabeza.position.y = lerpf(cabeza.position.y, objetivo_y, 1.0 - exp(-3.2 * delta))
	if not activo:
		velocity = Vector3.ZERO
		return
	var juego := get_parent()
	var valor := Vector2.ZERO
	if juego and juego.has_method("valor_palanca"):
		valor = juego.valor_palanca()
	var adelante := -global_transform.basis.z
	var derecha := global_transform.basis.x
	adelante.y = 0.0
	derecha.y = 0.0
	adelante = adelante.normalized()
	derecha = derecha.normalized()
	var dir := derecha * valor.x + adelante * (-valor.y)
	if dir.length() > 1.0:
		dir = dir.normalized()
	if not is_on_floor():
		velocity.y -= GRAVEDAD * delta
	elif depurar_sin_gravedad:
		velocity.y = 0.0
	else:
		velocity.y = -0.6
	var deseada := Vector3(dir.x * VEL, 0.0, dir.z * VEL)
	if dir.length() <= 0.05:
		_seguir_dir = Vector3.ZERO
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
	elif asistido_activo and _seguir_dir != Vector3.ZERO and _rodeo_vigente(valor, delta):
		# RODEO ACTIVO: la dirección fijada MANDA sobre la deseada. Si se
		# intercalara el movimiento normal, su avance parcial contra la
		# pared (la rendija de 3,5 cm hasta el muro) desharía cada frame
		# la salida del asistido y el cuerpo oscilaría clavado en la
		# esquina (medido en la sonda del rescate, caso B).
		velocity.x = _seguir_dir.x * VEL
		velocity.z = _seguir_dir.z * VEL
		var antes := global_position
		move_and_slide()
		var desp := Vector2(global_position.x - antes.x, global_position.z - antes.z).length()
		if desp < VEL * delta * 0.5:
			# el rodeo dejó de desplazar: se suelta y este mismo frame
			# se reintenta por la vía normal + asistido
			_seguir_dir = Vector3.ZERO
			velocity.x = deseada.x
			velocity.z = deseada.z
			move_and_slide()
			_deslizar_asistido(deseada, valor, delta)
		elif not is_on_wall():
			_seguir_dir = Vector3.ZERO  # obstáculo rodeado: rumbo libre
	else:
		velocity.x = deseada.x
		velocity.z = deseada.z
		move_and_slide()
		if asistido_activo:
			_deslizar_asistido(deseada, valor, delta)
	# balanceo leve al andar
	if dir.length() > 0.1 and is_on_floor():
		_balanceo += delta * 7.0
		cabeza.position.x = sin(_balanceo) * 0.016
	else:
		cabeza.position.x = lerpf(cabeza.position.x, 0.0, 0.2)

func _process(delta: float) -> void:
	if _palo_t >= 0.0:
		_palo_t += delta / 0.28
		if _palo_t >= 1.0:
			_palo_t = -1.0
			palo.visible = false
		else:
			var k := sin(_palo_t * PI)
			palo.rotation_degrees.x = 20.0 - k * 78.0
			palo.position.z = -0.55 - k * 0.22

func animar_palo() -> void:
	palo.visible = true
	_palo_t = 0.0

func animar_resortera(recarga: float) -> void:
	# jalado breve de la resortera al disparar/recargar
	var tw := create_tween()
	resortera.position.z = -0.62
	tw.tween_property(resortera, "position:z", -0.50, recarga * 0.45)
	tw.tween_property(resortera, "position:z", -0.62, recarga * 0.55)

func punto_disparo() -> Transform3D:
	return cabeza.global_transform

func posicion_ojos() -> Vector3:
	return cabeza.global_position
