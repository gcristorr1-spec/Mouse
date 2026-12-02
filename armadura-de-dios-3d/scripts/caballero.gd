extends CharacterBody3D

## El caballero de la fe: movimiento en el plano X/Z, salto, espadazo,
## guardia con la espada (bloquea cuerpo a cuerpo frontal), espada lanzada
## que vuelve (bumerán) y escudo de la fe (bloquea bolas de fuego).
## Frente del modelo = +Z local.

const GRAVEDAD := 22.0
const VELOCIDAD := 5.2
const SALTO := 8.6
const RADIO_GOLPE := 1.5

var vida := 3
var vida_max := 3
var espada_en_mano := true
var guardia_activa := false
var escudo_activo := false
var mirada := Vector3(0, 0, 1)  # dirección horizontal a la que mira
var joy_vector := Vector2.ZERO  # lo escribe el joystick táctil (mismo camino Input)

var bloqueos_guardia := 0
var bloqueos_escudo := 0
var danos_fuego := 0
var ultimo_bloqueo_guardia := false

var _camara: Camera3D
var _visual: Node3D
var _brazo_espada: Node3D
var _brazo_escudo: Node3D
var _espada_mano: Node3D
var _escudo_nodo: Node3D
var _pierna_i: MeshInstance3D
var _pierna_d: MeshInstance3D
var _ataque_t := -1.0
var _golpe_aplicado := false
var _invulnerable := 0.0
var _respawn := Vector3.ZERO
var _balanceo := 0.0
var _muerto := false

func _ready() -> void:
	add_to_group("jugador")
	_respawn = global_position
	_construir()

func fijar_camara(c: Camera3D) -> void:
	_camara = c

func _construir() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.5
	col.shape = cap
	col.position = Vector3(0, 0.78, 0)
	add_child(col)

	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	var armadura := Util.material("armadura")
	var oscuro := Util.material("oscuro")
	var piel := Util.material("piel")
	var acero := Util.material("acero")
	var oro := Util.material("oro")
	var tela := Util.material("tela")

	_pierna_i = Util.caja(Vector3(0.2, 0.52, 0.22), oscuro, Vector3(-0.12, 0.26, 0))
	_pierna_d = Util.caja(Vector3(0.2, 0.52, 0.22), oscuro, Vector3(0.12, 0.26, 0))
	_visual.add_child(_pierna_i)
	_visual.add_child(_pierna_d)
	# torso con coraza azul y cinturón dorado
	_visual.add_child(Util.caja(Vector3(0.62, 0.66, 0.34), armadura, Vector3(0, 0.88, 0)))
	_visual.add_child(Util.caja(Vector3(0.64, 0.1, 0.36), oro, Vector3(0, 0.58, 0)))
	# cabeza + yelmo con penacho rojo
	_visual.add_child(Util.caja(Vector3(0.34, 0.34, 0.34), piel, Vector3(0, 1.42, 0)))
	_visual.add_child(Util.caja(Vector3(0.4, 0.16, 0.4), acero, Vector3(0, 1.62, 0)))
	_visual.add_child(Util.caja(Vector3(0.1, 0.2, 0.44), tela, Vector3(0, 1.78, -0.02)))
	# ojos (frente +Z)
	var ojo_mat := Util.material_color(Color(0.08, 0.08, 0.1))
	_visual.add_child(Util.caja(Vector3(0.05, 0.05, 0.02), ojo_mat, Vector3(-0.08, 1.44, 0.18)))
	_visual.add_child(Util.caja(Vector3(0.05, 0.05, 0.02), ojo_mat, Vector3(0.08, 1.44, 0.18)))

	# brazo de la espada (pivote en el hombro derecho)
	_brazo_espada = Node3D.new()
	_brazo_espada.position = Vector3(0.42, 1.16, 0)
	_visual.add_child(_brazo_espada)
	_brazo_espada.add_child(Util.caja(Vector3(0.18, 0.52, 0.2), armadura, Vector3(0, -0.22, 0)))
	_espada_mano = Node3D.new()
	_espada_mano.position = Vector3(0, -0.48, 0.02)
	_brazo_espada.add_child(_espada_mano)
	_espada_mano.add_child(Util.caja(Vector3(0.05, 0.3, 0.05), Util.material("madera"), Vector3(0, -0.1, 0)))
	_espada_mano.add_child(Util.caja(Vector3(0.26, 0.05, 0.07), oro, Vector3(0, -0.26, 0)))
	_espada_mano.add_child(Util.caja(Vector3(0.07, 0.78, 0.03), acero, Vector3(0, -0.68, 0)))

	# brazo del escudo (izquierdo) con el escudo de la fe al frente
	_brazo_escudo = Node3D.new()
	_brazo_escudo.position = Vector3(-0.42, 1.16, 0)
	_visual.add_child(_brazo_escudo)
	_brazo_escudo.add_child(Util.caja(Vector3(0.18, 0.52, 0.2), armadura, Vector3(0, -0.22, 0)))
	_escudo_nodo = Util.caja(Vector3(0.56, 0.76, 0.07), Util.material("escudo"), Vector3(-0.1, -0.3, 0.12))
	_brazo_escudo.add_child(_escudo_nodo)

func _physics_process(delta: float) -> void:
	if _muerto:
		return
	_invulnerable = maxf(0.0, _invulnerable - delta)

	# --- entrada unificada: teclado (acciones Input) + joystick táctil ---
	var v := Input.get_vector("izquierda", "derecha", "adelante", "atras")
	v += joy_vector
	if v.length() > 1.0:
		v = v.normalized()

	guardia_activa = Input.is_action_pressed("guardia") and espada_en_mano and _ataque_t < 0.0
	escudo_activo = Input.is_action_pressed("escudo") and not guardia_activa

	var fwd := Vector3.FORWARD
	var rgt := Vector3.RIGHT
	if _camara:
		var b := _camara.global_transform.basis
		fwd = -b.z
		fwd.y = 0
		fwd = fwd.normalized()
		rgt = b.x
		rgt.y = 0
		rgt = rgt.normalized()
	var dir := rgt * v.x - fwd * v.y
	dir.y = 0
	if dir.length() > 1.0:
		dir = dir.normalized()

	var factor := 1.0
	if guardia_activa or escudo_activo:
		factor = 0.45
	velocity.x = dir.x * VELOCIDAD * factor
	velocity.z = dir.z * VELOCIDAD * factor
	if dir.length() > 0.1:
		mirada = dir.normalized()
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(mirada.x, mirada.z), 0.25)
		_balanceo += delta * 10.0
	else:
		_balanceo = 0.0

	if not is_on_floor():
		velocity.y -= GRAVEDAD * delta
	else:
		velocity.y = -0.5
		if Input.is_action_just_pressed("saltar") and not guardia_activa and not escudo_activo:
			velocity.y = SALTO
	move_and_slide()
	global_position.x = clampf(global_position.x, -21.0, 21.5)
	global_position.z = clampf(global_position.z, -15.5, 15.5)
	if global_position.y < -3.0:
		global_position = _respawn + Vector3(0, 0.2, 0)
		velocity = Vector3.ZERO

	# --- acciones de combate ---
	if Input.is_action_just_pressed("espada"):
		intentar_espadazo()
	if Input.is_action_just_pressed("lanzar"):
		intentar_lanzar()
	_procesar_ataque(delta)
	_animar(delta)

func intentar_espadazo() -> void:
	if espada_en_mano and _ataque_t < 0.0 and not guardia_activa and not escudo_activo:
		_ataque_t = 0.0
		_golpe_aplicado = false

func intentar_lanzar() -> void:
	if not espada_en_mano or guardia_activa or escudo_activo:
		return
	espada_en_mano = false
	_espada_mano.visible = false
	var lanzada = preload("res://scripts/espada_lanzada.gd").new()
	lanzada.position = global_position + Vector3(0, 1.15, 0) + mirada * 0.5
	lanzada.direccion = mirada
	lanzada.dueno = self
	get_parent().add_child(lanzada)

func recuperar_espada() -> void:
	espada_en_mano = true
	_espada_mano.visible = true

func _procesar_ataque(delta: float) -> void:
	if _ataque_t < 0.0:
		return
	_ataque_t += delta
	if _ataque_t >= 0.1 and not _golpe_aplicado:
		_golpe_aplicado = true
		for e in get_tree().get_nodes_in_group("enemigos"):
			if not is_instance_valid(e) or e.get("vida") == null or int(e.vida) <= 0:
				continue
			var d: Vector3 = e.global_position - global_position
			d.y = 0
			var alcance: float = RADIO_GOLPE + float(e.get("radio"))
			if d.length() <= alcance and mirada.dot(d.normalized()) > 0.25:
				e.recibir_dano(1, global_position)
	if _ataque_t >= 0.3:
		_ataque_t = -1.0

func _animar(delta: float) -> void:
	# balanceo de piernas al caminar
	var s := sin(_balanceo) * 0.5 if _balanceo > 0.0 else 0.0
	_pierna_i.rotation.x = s
	_pierna_d.rotation.x = -s
	# brazo de la espada: ataque / guardia / reposo
	if _ataque_t >= 0.0:
		var f := _ataque_t / 0.3
		_brazo_espada.rotation.x = lerpf(0.6, -1.9, f) if f < 0.5 else lerpf(-1.9, 0.2, (f - 0.5) * 2.0)
	elif guardia_activa:
		_brazo_espada.rotation.x = -1.25
		_brazo_espada.rotation.z = 0.5
	else:
		_brazo_espada.rotation.x = lerpf(_brazo_espada.rotation.x, 0.15, 0.3)
		_brazo_espada.rotation.z = lerpf(_brazo_espada.rotation.z, 0.0, 0.3)
	# brazo del escudo: alzado al bloquear
	if escudo_activo:
		_brazo_escudo.rotation.x = lerpf(_brazo_escudo.rotation.x, -0.85, 0.35)
	else:
		_brazo_escudo.rotation.x = lerpf(_brazo_escudo.rotation.x, 0.1, 0.2)
	# parpadeo breve al recibir daño
	_visual.visible = _invulnerable <= 0.0 or int(_invulnerable * 14.0) % 2 == 0

func golpe_cuerpo(origen: Vector3) -> String:
	## Golpe cuerpo a cuerpo de un enemigo. Devuelve "bloqueado" o "dano".
	if _invulnerable > 0.0 or _muerto:
		return "ignorado"
	var hacia: Vector3 = origen - global_position
	hacia.y = 0
	hacia = hacia.normalized()
	if guardia_activa and mirada.dot(hacia) > 0.2:
		bloqueos_guardia += 1
		ultimo_bloqueo_guardia = true
		_invulnerable = 0.35
		return "bloqueado"
	_recibir_dano(origen)
	return "dano"

func golpe_fuego(origen: Vector3) -> String:
	## Bola de fuego del dragón. El escudo de la fe la apaga.
	if _invulnerable > 0.0 or _muerto:
		return "ignorado"
	var hacia: Vector3 = origen - global_position
	hacia.y = 0
	hacia = hacia.normalized()
	if escudo_activo and mirada.dot(hacia) > -0.2:
		bloqueos_escudo += 1
		_invulnerable = 0.35
		return "bloqueado"
	danos_fuego += 1
	_recibir_dano(origen)
	return "dano"

func _recibir_dano(origen: Vector3) -> void:
	vida -= 1
	_invulnerable = 0.9
	var empuje: Vector3 = global_position - origen
	empuje.y = 0
	global_position += empuje.normalized() * 0.5
	if vida <= 0:
		_muerto = true
		await get_tree().create_timer(0.7).timeout
		vida = vida_max
		global_position = _respawn
		velocity = Vector3.ZERO
		_muerto = false
