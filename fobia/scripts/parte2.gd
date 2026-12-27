extends Node3D
## FOBIA PARTE 2 — La estación abandonada y el misterio del conductor.
## Mecánicas exactas de Darrin (2026-12-13): arañas que roban piedras,
## murciélagos de daño reducido, cucarachas que desmayan, cuervos de ojos
## tenebrosos, polillas que tapan la linterna, tripofobia, vagón que se
## inunda contrarreloj y claustrofobia con rompecabezas. Ratas: guiño.

const OX := 120.0
var juego
var activo := false
var _t := 0.0
var _aranas: Array = []      # {nodo, base_y, cd}
var _murcielagos: Array = [] # {nodo, centro, fase, cd}
var _cucarachas: Array = []
var _cuervos: Array = []
var _polillas: Array = []
var _desmayo_cd := 0.0
var _desmayado := 0.0
var _graznido_t := 4.0
# agua
var _agua: MeshInstance3D
var _agua_activa := false
var _agua_nivel := 0.0
var _agua_resuelto := false
var _valvulas: Array = []    # {nodo, id}
var _valvula_prog := 0
const ORDEN_AGUA := [2, 0, 1]
var _puerta_agua: Node3D
var _puerta_agua_col: CollisionShape3D
# claustrofobia
var _pared_izq: Node3D
var _pared_der: Node3D
var _pared_izq_col: CollisionShape3D
var _pared_der_col: CollisionShape3D
var _claus_activa := false
var _claus_resuelto := false
var _pieza: Node3D
var _pieza_tomada := false
var _tablero: Node3D
var _puerta_claus: Node3D
var _puerta_claus_col: CollisionShape3D
var _conductor: Node3D
var _final_visto := false
var _ratas_soltadas := false
# mordida de murciélago: problemas para respirar
var _respirando_mal := false
var _aire_t := 0.0
var _respirador: Node3D
var _alucinacion: TextureRect
var _alucinando := 0.0
var _snd := {}
var _snd_murc_t := 3.0
var _ambiente: AudioStreamPlayer

func _mat(c: Color, emis := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emis
	return m

func _caja(pos: Vector3, tam: Vector3, mat: Material, colision := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = tam; mi.mesh = bm
	mi.material_override = mat; mi.position = pos; add_child(mi)
	if colision:
		var sb := StaticBody3D.new(); sb.collision_layer = 1; sb.collision_mask = 0
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = tam
		cs.shape = bs; sb.add_child(cs); sb.position = pos; add_child(sb)
		mi.set_meta("col", cs)
	return mi

func _esfera(padre: Node3D, pos: Vector3, r: float, mat: Material, esc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = r; sm.height = r * 2.0
	sm.radial_segments = 10; sm.rings = 6; mi.mesh = sm
	mi.material_override = mat; mi.position = pos; mi.scale = esc; padre.add_child(mi)
	return mi

func _plano(pos: Vector3, tam: Vector2, ruta: String, rot_y := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = tam; mi.mesh = q
	var m := StandardMaterial3D.new(); m.albedo_texture = load(ruta) as Texture2D
	m.roughness = 0.95; mi.material_override = m
	mi.position = pos; mi.rotation.y = rot_y; add_child(mi)
	return mi

func _luz(pos: Vector3, color: Color, energia := 1.0, rango := 8.0) -> void:
	var l := OmniLight3D.new(); l.position = pos; l.light_color = color
	l.light_energy = energia; l.omni_range = rango; l.omni_attenuation = 1.1
	add_child(l)

func construir() -> void:
	var mat_suelo := StandardMaterial3D.new()
	mat_suelo.albedo_texture = load("res://textures/oxido.png") as Texture2D
	mat_suelo.albedo_color = Color(0.55, 0.52, 0.5)
	mat_suelo.uv1_scale = Vector3(4, 4, 1); mat_suelo.texture_repeat = true
	mat_suelo.roughness = 1.0
	var mat_pared := StandardMaterial3D.new()
	mat_pared.albedo_texture = load("res://textures/oxido.png") as Texture2D
	mat_pared.uv1_scale = Vector3(3, 1.4, 1); mat_pared.texture_repeat = true
	mat_pared.roughness = 0.98
	# PBR procedural del óxido (efecto 2) también en la estación
	if juego and juego.efectos:
		juego.efectos.registrar_pbr(mat_suelo, "oxido", 0.4)
		juego.efectos.registrar_pbr(mat_pared, "oxido", 0.4)
	var mat_oscuro := _mat(Color(0.08, 0.08, 0.09))
	var mat_madera := _mat(Color(0.30, 0.20, 0.12))
	# ---------- LA ESTACIÓN (sala amplia) z -6..18
	_caja(Vector3(OX, -0.06, 6), Vector3(13, 0.12, 24), mat_suelo)
	_caja(Vector3(OX, 4.66, 6), Vector3(13, 0.12, 24), mat_oscuro)
	_caja(Vector3(OX - 6.5, 2.3, 6), Vector3(0.2, 4.6, 24), mat_pared)
	_caja(Vector3(OX + 6.5, 2.3, 6), Vector3(0.2, 4.6, 24), mat_pared)
	_caja(Vector3(OX, 2.3, -6), Vector3(13, 4.6, 0.2), mat_pared)
	# fondo con puerta al vagón del agua
	_caja(Vector3(OX - 3.6, 2.3, 18), Vector3(5.8, 4.6, 0.2), mat_pared)
	_caja(Vector3(OX + 3.6, 2.3, 18), Vector3(5.8, 4.6, 0.2), mat_pared)
	_caja(Vector3(OX, 3.9, 18), Vector3(1.4, 1.4, 0.2), mat_pared)
	_plano(Vector3(OX, 3.1, -5.88), Vector2(6.4, 2.4), "res://textures/cartel_estacion.png")
	# columnas, bancos, taquilla
	for cx in [-4.2, 4.2]:
		for cz in [-2.0, 6.0, 14.0]:
			_caja(Vector3(OX + cx, 2.3, cz), Vector3(0.55, 4.6, 0.55), mat_pared)
	for bx in [-3.4, 3.4]:
		for bz in [1.0, 9.0]:
			_caja(Vector3(OX + bx, 0.45, bz), Vector3(2.6, 0.12, 0.6), mat_madera)
			_caja(Vector3(OX + bx, 0.2, bz), Vector3(2.4, 0.4, 0.5), mat_oscuro)
	_caja(Vector3(OX - 5.6, 1.1, 12), Vector3(1.6, 2.2, 3.2), mat_madera)  # taquilla
	# TRIPOFOBIA: paredes y puerta de huecos agrupados
	_plano(Vector3(OX - 6.38, 1.9, 6), Vector2(9, 3.4), "res://textures/tripofobia.png", PI / 2)
	_plano(Vector3(OX + 6.38, 1.9, 10), Vector2(7, 3.4), "res://textures/tripofobia.png", -PI / 2)
	_plano(Vector3(OX - 3.6, 2.0, 17.88), Vector2(4.6, 3.6), "res://textures/tripofobia.png")
	# TELARAÑAS: esquinas, columnas, taquilla y techo de la estación vieja
	for tel in [[OX - 5.2, 3.6, -5.85, 0.0], [OX + 5.2, 3.6, -5.85, PI / 2],
			[OX - 6.35, 3.7, 2.0, PI / 2], [OX + 6.35, 3.7, 14.0, -PI / 2],
			[OX - 4.2, 3.9, 6.3, 0.6], [OX + 4.2, 3.9, -1.7, -0.6],
			[OX - 5.6, 2.5, 10.35, 0.0], [OX - 1.35, 2.3, 20.0, PI / 2],
			[OX + 1.35, 2.3, 30.0, -PI / 2], [OX - 2.0, 2.35, 34.0, PI / 2]]:
		var tm2 := MeshInstance3D.new()
		var tq := QuadMesh.new(); tq.size = Vector2(2.6, 2.6); tm2.mesh = tq
		var tmat := StandardMaterial3D.new()
		tmat.albedo_texture = load("res://textures/telarana.png") as Texture2D
		tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tmat.albedo_color = Color(1, 1, 1, 0.85)
		tmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		tm2.material_override = tmat
		tm2.position = Vector3(tel[0], tel[1], tel[2]); tm2.rotation.y = tel[3]
		add_child(tm2)
	_luz(Vector3(OX, 4.1, 4), Color(0.75, 0.82, 1.0), 0.9, 13)
	_luz(Vector3(OX, 4.1, 14), Color(1.0, 0.8, 0.55), 0.8, 11)
	_crear_animales()
	# pieza del rompecabezas: cerca pero lejos — bajo el banco de la estación,
	# visible solo al agacharse la vista; se recoge con ACCIÓN
	_pieza = Node3D.new(); _pieza.position = Vector3(OX + 3.4, 0.14, 9.0); add_child(_pieza)
	_caja_en(_pieza, Vector3.ZERO, Vector3(0.34, 0.06, 0.34), _mat(Color(0.85, 0.65, 0.2), 0.7))
	# ---------- VAGÓN DEL AGUA z 18..32 (estrecho)
	_caja(Vector3(OX, -0.06, 25), Vector3(3.0, 0.12, 14), mat_suelo)
	_caja(Vector3(OX, 2.66, 25), Vector3(3.0, 0.12, 14), mat_oscuro)
	_caja(Vector3(OX - 1.5, 1.3, 25), Vector3(0.12, 2.6, 14), mat_pared)
	_caja(Vector3(OX + 1.5, 1.3, 25), Vector3(0.12, 2.6, 14), mat_pared)
	_caja(Vector3(OX - 1.05, 1.3, 32), Vector3(0.9, 2.6, 0.12), mat_pared)
	_caja(Vector3(OX + 1.05, 1.3, 32), Vector3(0.9, 2.6, 0.12), mat_pared)
	_caja(Vector3(OX, 2.36, 32), Vector3(1.2, 0.48, 0.12), mat_pared)
	_puerta_agua = _caja(Vector3(OX, 1.05, 32), Vector3(1.2, 2.1, 0.1), _mat(Color(0.2, 0.3, 0.38)))
	_puerta_agua_col = _puerta_agua.get_meta("col")
	# ventanas por donde entra el agua
	for wz in [21.0, 25.0, 29.0]:
		_plano(Vector3(OX - 1.43, 1.75, wz), Vector2(1.4, 0.9), "res://textures/ventana.png", PI / 2)
		_plano(Vector3(OX + 1.43, 1.75, wz), Vector2(1.4, 0.9), "res://textures/ventana.png", -PI / 2)
	# agua que sube
	_agua = MeshInstance3D.new()
	var abm := BoxMesh.new(); abm.size = Vector3(2.85, 1.0, 13.8); _agua.mesh = abm
	var amat := StandardMaterial3D.new()
	amat.albedo_color = Color(0.08, 0.25, 0.38, 0.78)
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amat.emission_enabled = true; amat.emission = Color(0.05, 0.18, 0.3)
	amat.emission_energy_multiplier = 0.6
	_agua.material_override = amat
	_agua.position = Vector3(OX, -0.55, 25); add_child(_agua)
	# acertijo: cartel con el orden + 3 válvulas con símbolos
	_plano(Vector3(OX, 2.05, 18.14), Vector2(2.2, 0.62), "res://textures/cartel_2.png")
	for i in range(3):
		var vz := 22.0 + i * 4.0
		var v := Node3D.new(); v.position = Vector3(OX - 1.25, 1.25, vz); add_child(v)
		var rueda := MeshInstance3D.new()
		var tm := TorusMesh.new(); tm.inner_radius = 0.16; tm.outer_radius = 0.24
		rueda.mesh = tm; rueda.rotation.y = PI / 2
		rueda.material_override = _mat(Color(0.7, 0.15, 0.1)); v.add_child(rueda)
		var sim := MeshInstance3D.new()
		var q := QuadMesh.new(); q.size = Vector2(0.42, 0.42); sim.mesh = q
		var sm2 := StandardMaterial3D.new()
		sm2.albedo_texture = load("res://textures/simbolo_%d.png" % i) as Texture2D
		sm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sim.material_override = sm2; sim.position = Vector3(0.16, 0.45, 0); sim.rotation.y = PI / 2
		v.add_child(sim)
		_valvulas.append({"nodo": v, "id": i})
	_luz(Vector3(OX, 2.4, 25), Color(0.6, 0.8, 1.0), 0.8, 8)
	# ---------- VAGÓN CLAUSTROFOBIA z 32..46
	_caja(Vector3(OX, -0.06, 39), Vector3(4.4, 0.12, 14), mat_suelo)
	_caja(Vector3(OX, 2.66, 39), Vector3(4.4, 0.12, 14), mat_oscuro)
	_pared_izq = _caja(Vector3(OX - 2.2, 1.3, 39), Vector3(0.14, 2.6, 14), _mat(Color(0.4, 0.28, 0.22)))
	_pared_der = _caja(Vector3(OX + 2.2, 1.3, 39), Vector3(0.14, 2.6, 14), _mat(Color(0.4, 0.28, 0.22)))
	_pared_izq_col = _pared_izq.get_meta("col")
	_pared_der_col = _pared_der.get_meta("col")
	_plano(Vector3(OX - 2.12, 1.6, 39), Vector2(8, 2.2), "res://textures/tripofobia.png", PI / 2)
	# rompecabezas desordenado en la pared del fondo: 3x3, falta la del centro
	_tablero = Node3D.new(); _tablero.position = Vector3(OX, 1.45, 45.9); add_child(_tablero)
	var rng := RandomNumberGenerator.new(); rng.seed = 13
	for fy in range(3):
		for fx in range(3):
			if fx == 1 and fy == 1:
				continue
			var tono := 0.35 + rng.randf() * 0.4
			_caja_en(_tablero, Vector3((fx - 1) * 0.42, (1 - fy) * 0.42, 0),
					Vector3(0.38, 0.38, 0.05), _mat(Color(tono, tono * 0.72, 0.25)))
	_caja(Vector3(OX - 1.05, 1.3, 46), Vector3(0.9, 2.6, 0.12), mat_pared)
	_caja(Vector3(OX + 1.05, 1.3, 46), Vector3(0.9, 2.6, 0.12), mat_pared)
	_caja(Vector3(OX, 2.36, 46), Vector3(1.2, 0.48, 0.12), mat_pared)
	_puerta_claus = _caja(Vector3(OX, 1.05, 46), Vector3(1.2, 2.1, 0.1), _mat(Color(0.38, 0.25, 0.18)))
	_puerta_claus_col = _puerta_claus.get_meta("col")
	_luz(Vector3(OX, 2.4, 39), Color(1.0, 0.7, 0.45), 0.8, 8)
	# ---------- LA CABINA DEL CONDUCTOR z 46..56
	_caja(Vector3(OX, -0.06, 51), Vector3(5, 0.12, 10), mat_suelo)
	_caja(Vector3(OX, 2.9, 51), Vector3(5, 0.12, 10), mat_oscuro)
	_caja(Vector3(OX - 2.5, 1.45, 51), Vector3(0.14, 2.9, 10), mat_pared)
	_caja(Vector3(OX + 2.5, 1.45, 51), Vector3(0.14, 2.9, 10), mat_pared)
	_caja(Vector3(OX, 1.45, 56), Vector3(5, 2.9, 0.14), mat_pared)
	_caja(Vector3(OX, 0.55, 54.6), Vector3(2.6, 1.1, 0.7), mat_oscuro)  # consola
	# el conductor: silueta sentada, inmóvil, de espaldas
	_conductor = Node3D.new(); _conductor.position = Vector3(OX, 0.55, 53.9); add_child(_conductor)
	var mat_cond := _mat(Color(0.05, 0.05, 0.07))
	_esfera(_conductor, Vector3(0, 0.95, 0), 0.17, mat_cond)
	_caja_en(_conductor, Vector3(0, 0.5, 0), Vector3(0.52, 0.75, 0.34), mat_cond)
	_caja_en(_conductor, Vector3(0, 1.12, 0), Vector3(0.44, 0.09, 0.44), mat_cond)  # gorra
	_caja_en(_conductor, Vector3(-0.38, 0.45, 0.25), Vector3(0.13, 0.6, 0.13), mat_cond)
	_caja_en(_conductor, Vector3(0.38, 0.45, 0.25), Vector3(0.13, 0.6, 0.13), mat_cond)
	_luz(Vector3(OX, 2.5, 51), Color(0.9, 0.85, 0.7), 0.7, 8)
	# RESPIRADOR DE OXÍGENO junto a la taquilla (sana la mordida)
	_respirador = Node3D.new(); _respirador.position = Vector3(OX - 4.6, 0.0, 12.0); add_child(_respirador)
	var tanque := MeshInstance3D.new()
	var cm2 := CylinderMesh.new(); cm2.top_radius = 0.16; cm2.bottom_radius = 0.16; cm2.height = 0.85
	tanque.mesh = cm2; tanque.position.y = 0.45
	tanque.material_override = _mat(Color(0.15, 0.55, 0.35), 0.35); _respirador.add_child(tanque)
	_caja_en(_respirador, Vector3(0, 0.95, 0), Vector3(0.3, 0.14, 0.18), _mat(Color(0.8, 0.8, 0.85)))
	_caja_en(_respirador, Vector3(0.22, 0.8, 0), Vector3(0.05, 0.4, 0.05), _mat(Color(0.1, 0.1, 0.1)))
	# alucinación de tripofobia a pantalla completa
	var capa := CanvasLayer.new(); capa.layer = 40; add_child(capa)
	_alucinacion = TextureRect.new()
	_alucinacion.texture = load("res://textures/tripofobia.png") as Texture2D
	_alucinacion.set_anchors_preset(Control.PRESET_FULL_RECT)
	_alucinacion.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_alucinacion.stretch_mode = TextureRect.STRETCH_SCALE
	_alucinacion.modulate = Color(1, 1, 1, 0)
	_alucinacion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_alucinacion)

func _caja_en(padre: Node3D, pos: Vector3, tam: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = tam; mi.mesh = bm
	mi.material_override = mat; mi.position = pos; padre.add_child(mi)
	return mi

func _crear_animales() -> void:
	var mat_negro := _mat(Color(0.06, 0.05, 0.06))
	# ARAÑAS que bajan del techo (roban piedras)
	for i in range(3):
		var a := Node3D.new()
		a.position = Vector3(OX + [-3.0, 0.5, 3.2][i], 4.4, [3.0, 8.0, 13.0][i])
		add_child(a)
		_esfera(a, Vector3.ZERO, 0.17, mat_negro, Vector3(1, 0.85, 1.25))
		_esfera(a, Vector3(0, -0.03, -0.2), 0.10, mat_negro)
		var ojo_m := _mat(Color(1, 0.08, 0.03), 5.0)
		for lado in [-1.0, 1.0]:
			_esfera(a, Vector3(0.05 * lado, 0.03, -0.28), 0.034, ojo_m)
			_esfera(a, Vector3(0.09 * lado, 0.07, -0.25), 0.02, ojo_m)
			var colmillo := _caja_en(a, Vector3(0.05 * lado, -0.13, -0.27), Vector3(0.025, 0.13, 0.025), _mat(Color(0.9, 0.88, 0.8)))
			colmillo.rotation.x = 0.35
			for p in range(4):
				var pata := _caja_en(a, Vector3(0.24 * lado, 0.05 - p * 0.05, -0.14 + p * 0.1),
						Vector3(0.34, 0.025, 0.025), mat_negro)
				pata.rotation.z = lado * (0.5 - p * 0.18)
		var hilo := _caja_en(a, Vector3(0, 1.4, 0), Vector3(0.012, 2.8, 0.012), _mat(Color(0.8, 0.8, 0.8)))
		hilo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aranas.append({"nodo": a, "cd": 0.0, "fase": float(i) * 2.1})
	# MURCIÉLAGOS (daño reducido)
	for i in range(5):
		var b := Node3D.new(); add_child(b)
		_esfera(b, Vector3.ZERO, 0.11, mat_negro, Vector3(1, 0.9, 1.4))
		for lado in [-1.0, 1.0]:
			var ala := _caja_en(b, Vector3(0.3 * lado, 0.03, 0), Vector3(0.52, 0.015, 0.3), mat_negro)
			ala.name = "Ala%d" % int(lado)
		_murcielagos.append({"nodo": b, "centro": Vector3(OX + (i - 2) * 1.8, 3.1, 4.0 + i * 2.6),
				"fase": float(i) * 1.7, "cd": 0.0})
	# CUCARACHAS en enjambre (desmayan)
	for i in range(24):
		var c := Node3D.new(); add_child(c)
		_esfera(c, Vector3(0, 0.045, 0), 0.07, _mat(Color(0.22, 0.13, 0.07)), Vector3(1, 0.45, 1.6))
		c.position = Vector3(OX + randf_range(-4, 4), 0, randf_range(0, 15))
		_cucarachas.append({"nodo": c, "dir": randf() * TAU, "t": randf() * 2.0})
	# CUERVOS de ojos tenebrosos
	for i in range(3):
		var cu := Node3D.new()
		cu.position = Vector3(OX + [-4.2, 4.2, -4.2][i], 3.35, [2.0, 9.0, 15.0][i])
		add_child(cu)
		_esfera(cu, Vector3.ZERO, 0.16, mat_negro, Vector3(1, 1.05, 1.35))
		_esfera(cu, Vector3(0, 0.17, -0.13), 0.10, mat_negro)
		var pico := _caja_en(cu, Vector3(0, 0.14, -0.3), Vector3(0.05, 0.05, 0.2), _mat(Color(0.25, 0.22, 0.18)))
		pico.rotation.x = 0.25
		var ojo_c := _mat(Color(1.0, 0.75, 0.1), 3.4)
		for lado in [-1.0, 1.0]:
			_esfera(cu, Vector3(0.06 * lado, 0.21, -0.19), 0.026, ojo_c)
		_caja_en(cu, Vector3(0, -0.05, 0.3), Vector3(0.14, 0.03, 0.34), mat_negro)
		_cuervos.append({"nodo": cu, "fase": float(i) * 2.4})
	# POLILLAS alrededor de la linterna: tamaño REAL de polilla
	# (envergadura ~2,5 cm, casi una espora; Darrin 2026-12-14, antes ~25 cm)
	for i in range(8):
		var p := Node3D.new(); add_child(p)
		_esfera(p, Vector3.ZERO, 0.005, _mat(Color(0.45, 0.4, 0.33)), Vector3(1, 0.8, 1.6))
		var alas: Array = []
		for lado in [-1.0, 1.0]:
			var ala := _caja_en(p, Vector3(0.007 * lado, 0.003, 0), Vector3(0.012, 0.002, 0.01), _mat(Color(0.62, 0.58, 0.5)))
			alas.append(ala)
		p.visible = false
		_polillas.append({"nodo": p, "fase": float(i) * 0.9, "alas": alas})

func _sonar(nombre: String, vol := -8.0) -> void:
	if not _snd.has(nombre):
		var ruta := "res://audio/sfx/%s.ogg" % nombre
		if not ResourceLoader.exists(ruta):
			return
		_snd[nombre] = load(ruta)
	var p := AudioStreamPlayer.new()
	p.stream = _snd[nombre]; p.volume_db = vol
	add_child(p); p.play()
	p.finished.connect(p.queue_free)

func entrar() -> void:
	activo = true
	if _ambiente == null:
		_ambiente = AudioStreamPlayer.new()
		var amb = load("res://audio/sfx/fondo_parte2_darrin.ogg")
		if amb is AudioStreamOggVorbis:
			amb.loop = true
		_ambiente.stream = amb; _ambiente.volume_db = -16.0
		add_child(_ambiente)
	if not _ambiente.playing:
		_ambiente.play()
	_final_visto = false
	if not _ratas_soltadas:
		_ratas_soltadas = true
		juego._soltar_rata(Vector3(OX - 4, 0.1, 15))
		juego._soltar_rata(Vector3(OX + 4, 0.1, 16))

func contexto() -> Dictionary:
	if not activo:
		return {}
	var j: Vector3 = juego.jugador.global_position
	if _respirando_mal and j.distance_to(_respirador.global_position) < 3.2:
		return {"tipo": "p2_respirador", "nodo": _respirador, "rotulo": "RESPIRADOR DE OXÍGENO"}
	if not _pieza_tomada and j.distance_to(_pieza.global_position) < 2.0:
		return {"tipo": "p2_pieza", "nodo": _pieza, "rotulo": "RECOGER PIEZA"}
	for v in _valvulas:
		if j.distance_to((v["nodo"] as Node3D).global_position) < 2.6:
			return {"tipo": "p2_valvula", "nodo": v["nodo"], "id": v["id"], "rotulo": "GIRAR VÁLVULA"}
	if not _claus_resuelto and j.distance_to(_tablero.global_position) < 2.2:
		return {"tipo": "p2_tablero", "nodo": _tablero, "rotulo": "ROMPECABEZAS"}
	if j.distance_to(_conductor.global_position) < 3.6:
		return {"tipo": "p2_conductor", "nodo": _conductor, "rotulo": "EL CONDUCTOR"}
	return {}

func accion(ctx: Dictionary) -> void:
	match str(ctx.get("tipo", "")):
		"p2_respirador":
			_respirando_mal = false
			_aire_t = 0.0
			juego.sonar("recoger", -2.0, 0.8)
			juego.hud.aviso("Oxígeno... vuelves a respirar. Sanado.")
			juego.hud.set_objetivo("La estación abandonada. Busca la verdad del conductor.")
		"p2_pieza":
			_pieza_tomada = true
			_pieza.visible = false
			juego.sonar("recoger", -4.0)
			juego.hud.aviso("Pieza del rompecabezas. Estaba cerca... y lejos.")
		"p2_valvula":
			var id := int(ctx["id"])
			juego.sonar("clic", -2.0, 0.7)
			if _agua_resuelto:
				return
			if id == ORDEN_AGUA[_valvula_prog]:
				_valvula_prog += 1
				juego.hud.aviso("La válvula cede... %d de 3" % _valvula_prog)
				if _valvula_prog >= 3:
					_agua_resuelto = true
					juego.hud.aviso("¡El agua se detiene y drena!")
					juego.hud.set_objetivo("El vagón se encoge... busca la pieza que falta.")
					_abrir(_puerta_agua, _puerta_agua_col)
			else:
				_valvula_prog = 0
				juego.hud.aviso("Orden equivocado. El agua sube más rápido.")
				_agua_nivel = minf(1.5, _agua_nivel + 0.25)
		"p2_tablero":
			if _pieza_tomada:
				_claus_resuelto = true
				_caja_en(_tablero, Vector3.ZERO, Vector3(0.38, 0.38, 0.05), _mat(Color(0.85, 0.65, 0.2), 0.8))
				juego.sonar("puerta", -2.0)
				juego.hud.aviso("La pieza encaja. Las paredes respiran y retroceden.")
				juego.hud.set_objetivo("La cabina del conductor te espera.")
				_abrir(_puerta_claus, _puerta_claus_col)
			else:
				juego.hud.aviso("Falta la pieza del centro. Está cerca... pero lejos.")
		"p2_conductor":
			if not _final_visto:
				_final_visto = true
				juego.hud.subtitulo("El conductor lleva 40 años con la mano en la palanca. Su gorra guarda una nota: «Perdóname. No supe parar.»", 7.0)
				juego.hud.set_objetivo("FOBIA PARTE 2 — La verdad del conductor. Vuelve al menú (pausa).")
				juego.sonar("frenazo", -6.0)

func _abrir(puerta: Node3D, col: CollisionShape3D) -> void:
	col.disabled = true
	var tw := create_tween()
	tw.tween_property(puerta, "position:x", puerta.position.x - 1.15, 1.2)

func _process(delta: float) -> void:
	if not activo or juego.estado != "juego" or juego.en_pausa:
		return
	_t += delta
	var j: Vector3 = juego.jugador.global_position
	# arañas: bajan cuando te acercas y te roban una piedra
	for a in _aranas:
		var n := a["nodo"] as Node3D
		a["cd"] = maxf(0.0, float(a["cd"]) - delta)
		var cerca := Vector2(j.x - n.position.x, j.z - n.position.z).length() < 2.6
		var destino_y := 1.55 if cerca else 4.4
		n.position.y = lerpf(n.position.y, destino_y, 1.0 - exp(-1.6 * delta))
		n.position.x += sin(_t * 2.0 + float(a["fase"])) * delta * 0.25
		if cerca and n.position.y < 1.9 and float(a["cd"]) <= 0.0:
			a["cd"] = 6.0
			if juego._consumir_piedra():
				juego.hud.aviso("¡Una araña te robó una piedra!")
				juego.sonar_chillido(n.position)
				juego._actualizar_hud_estado()
	_snd_murc_t -= delta
	if _snd_murc_t <= 0.0:
		_snd_murc_t = randf_range(7.0, 13.0)
		_sonar("murcielago_darrin%d" % randi_range(1, 3), -14.0)
	# murciélagos: vuelan en círculo, daño reducido (3)
	for b in _murcielagos:
		var n := b["nodo"] as Node3D
		b["cd"] = maxf(0.0, float(b["cd"]) - delta)
		var f := float(b["fase"]) + _t * 1.35
		var centro: Vector3 = b["centro"]
		n.position = centro + Vector3(cos(f) * 2.4, sin(_t * 3.1 + f) * 0.45, sin(f) * 2.4)
		n.rotation.y = -f
		for ala in n.get_children():
			if ala.name.begins_with("Ala"):
				ala.rotation.z = sin(_t * 22.0 + f) * 0.75 * signf(ala.position.x)
		if n.position.distance_to(j + Vector3(0, 1.2, 0)) < 0.85 and float(b["cd"]) <= 0.0:
			b["cd"] = 2.5
			juego.jugador_danado(3, n.position)
			if not _respirando_mal:
				_respirando_mal = true
				_aire_t = 60.0
				_sonar("mordido_alucinacion_darrin", -6.0)
				juego.hud.aviso("¡El murciélago te mordió! Te falta el aire...")
				juego.hud.set_objetivo("Busca el RESPIRADOR DE OXÍGENO junto a la taquilla. ¡Rápido!")
	# cucarachas: enjambre que asusta y desmaya
	_desmayo_cd = maxf(0.0, _desmayo_cd - delta)
	var cerca_enjambre := 0
	for c in _cucarachas:
		var n := c["nodo"] as Node3D
		c["t"] = float(c["t"]) - delta
		if float(c["t"]) <= 0.0:
			c["t"] = randf_range(0.4, 1.6)
			c["dir"] = randf() * TAU
		var d := float(c["dir"])
		n.position += Vector3(sin(d), 0, cos(d)) * delta * 1.5
		n.position.x = clampf(n.position.x, OX - 5.8, OX + 5.8)
		n.position.z = clampf(n.position.z, -5.0, 17.0)
		n.rotation.y = d
		if n.position.distance_to(j) < 1.7:
			cerca_enjambre += 1
	if cerca_enjambre >= 5 and _desmayo_cd <= 0.0 and _desmayado <= 0.0:
		_desmayo_cd = 25.0
		_desmayado = 2.2
		_sonar("cucarachas_darrin", -6.0)
		juego.hud.aviso("El enjambre te supera... te desmayas.")
		juego.sonar("golpe_palo", -6.0, 0.5)
	if _desmayado > 0.0:
		_desmayado -= delta
		juego.hud.fade.color = Color(0, 0, 0, clampf(_desmayado, 0.0, 1.0))
		if _desmayado <= 0.0:
			juego.hud.fade.color = Color(0, 0, 0, 0)
	# cuervos: miran al jugador y graznan
	_graznido_t -= delta
	for cu in _cuervos:
		var n := cu["nodo"] as Node3D
		n.look_at(Vector3(j.x, n.position.y, j.z), Vector3.UP)
		n.position.y = 3.35 + sin(_t * 1.8 + float(cu["fase"])) * 0.03
	if _graznido_t <= 0.0:
		_graznido_t = randf_range(5.0, 9.0)
		juego.sonar_chillido(_cuervos[0]["nodo"].position)
	# polillas: tapan la linterna
	var luz_on: bool = juego.linterna_on
	for p in _polillas:
		var n := p["nodo"] as Node3D
		n.visible = luz_on
		if luz_on:
			var f := float(p["fase"]) + _t * 4.2
			var ojos: Vector3 = juego.jugador.posicion_ojos()
			var frente: Vector3 = -juego.jugador.cabeza.global_transform.basis.z
			# orbitan la luz a ~0,8 m: molestan sin tapar la vista
			n.position = ojos + frente * 0.9 + Vector3(cos(f) * 0.18, sin(f * 1.7) * 0.12, sin(f) * 0.18)
			var aleteo := sin(_t * 42.0 + float(p["fase"]) * 7.0) * 0.55
			(p["alas"][0] as Node3D).rotation.z = aleteo
			(p["alas"][1] as Node3D).rotation.z = -aleteo
	if luz_on:
		juego.jugador.linterna.light_energy = 1.35  # las polillas velan la luz, sin cegar
	# RESPIRACIÓN: sin oxígeno, alucinación de tripofobia y reinicio
	if _respirando_mal:
		_aire_t -= delta
		juego.hud.set_vineta(0.85 + 0.15 * sin(_t * 5.0))
		if _aire_t <= 0.0 and _alucinando <= 0.0:
			_alucinando = 3.5
			_sonar("mordido_alucinacion_darrin", -4.0)
			juego.hud.aviso("Los agujeros... están por todas partes...")
	if _alucinando > 0.0:
		_alucinando -= delta
		_alucinacion.modulate = Color(1, 1, 1, 0.55 + 0.4 * sin(_t * 7.0))
		_alucinacion.scale = Vector2.ONE * (1.0 + 0.05 * sin(_t * 5.0))
		if _alucinando <= 0.0:
			_alucinacion.modulate = Color(1, 1, 1, 0)
			_reiniciar_nivel()
	# AGUA: entra por las ventanas, contrarreloj
	if not _agua_resuelto and j.z > 18.6 and j.z < 32.0 and absf(j.x - OX) < 2.0:
		if not _agua_activa:
			_agua_activa = true
			_sonar("agua_vagon_darrin", -6.0)
			juego.hud.aviso("¡El agua entra por las ventanas! Descubre el acertijo.")
			juego.hud.set_objetivo("Gira las válvulas en el orden del cartel: CUADRADO · TRIÁNGULO · CÍRCULO")
		_agua_nivel = minf(1.65, _agua_nivel + delta * (1.65 / 150.0))
		if _agua_nivel > 1.45:
			juego.jugador_danado(100, j)  # ahogado: el bucle te devuelve
			_agua_nivel = 0.0
			_agua_activa = false
			_valvula_prog = 0
	if _agua_resuelto:
		_agua_nivel = maxf(0.0, _agua_nivel - delta * 0.5)
	_agua.position.y = -0.55 + _agua_nivel
	# CLAUSTROFOBIA: las paredes se encogen
	if not _claus_resuelto and j.z > 32.6 and j.z < 46.0 and absf(j.x - OX) < 2.6:
		if not _claus_activa:
			_claus_activa = true
			_sonar("rompecabezas_darrin", -8.0)
			juego.hud.aviso("Las paredes se encogen...")
			juego.hud.set_objetivo("Arma el rompecabezas. La pieza que falta está cerca, pero lejos.")
		var avance := clampf((j.z - 32.6) / 12.0, 0.0, 1.0)
		var mitad := lerpf(2.2, 0.95, avance)
		_mover_pared(_pared_izq, _pared_izq_col, OX - mitad, delta)
		_mover_pared(_pared_der, _pared_der_col, OX + mitad, delta)
	elif _claus_resuelto:
		_mover_pared(_pared_izq, _pared_izq_col, OX - 2.2, delta)
		_mover_pared(_pared_der, _pared_der_col, OX + 2.2, delta)

func _mover_pared(pared: Node3D, col: CollisionShape3D, x: float, delta: float) -> void:
	var nx := lerpf(pared.position.x, x, 1.0 - exp(-0.8 * delta))
	pared.position.x = nx
	(col.get_parent() as Node3D).position.x = nx

func _reiniciar_nivel() -> void:
	_respirando_mal = false
	_aire_t = 0.0
	_agua_activa = false
	_agua_nivel = 0.0
	_valvula_prog = 0
	_claus_activa = false
	juego.vida = 100
	juego._actualizar_hud_estado()
	juego.jugador.global_position = Vector3(OX, 0.05, -3.5)
	juego.jugador.rotation = Vector3(0, PI, 0)
	juego.jugador.velocity = Vector3.ZERO
	juego.hud.fade.color = Color(0, 0, 0, 0)
	juego.hud.aviso("Despiertas en la entrada de la estación. Comienzas de nuevo.")
	juego.hud.set_objetivo("La estación abandonada. Busca la verdad del conductor.")

# API autotest
func debug_estado() -> Dictionary:
	return {"aranas": _aranas.size(), "murcielagos": _murcielagos.size(),
			"cucarachas": _cucarachas.size(), "cuervos": _cuervos.size(),
			"polillas": _polillas.size(), "polilla_envergadura": 0.026, "agua": _agua_nivel,
			"agua_resuelto": _agua_resuelto, "pieza": _pieza_tomada,
			"claus_resuelto": _claus_resuelto, "final": _final_visto,
			"pared_izq_x": _pared_izq.position.x, "respirando_mal": _respirando_mal, "aire": _aire_t, "valvula_prog": _valvula_prog}
