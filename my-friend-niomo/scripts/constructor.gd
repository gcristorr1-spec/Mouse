class_name Constructor
extends Node3D
## Constructor procedural compartido de los 10 mundos (ver CONTRATO.md).
## Todos los métodos reciben coordenadas LOCALES del mundo. Los props sólidos
## crean su StaticBody3D (capa 1). El juego instancia aparte farol y puertas.

const ANCHO := 44.0
const FONDO := 32.0

var _texs := {}
var mat_farol_apagado: StandardMaterial3D
var mat_farol_luz: StandardMaterial3D
var mat_agua: StandardMaterial3D
var mat_ventana: StandardMaterial3D

func _init() -> void:
	mat_farol_apagado = StandardMaterial3D.new()
	mat_farol_apagado.albedo_color = Color(0.45, 0.38, 0.3)
	mat_farol_apagado.roughness = 0.7
	mat_farol_luz = StandardMaterial3D.new()
	mat_farol_luz.albedo_texture = tex("window")
	mat_farol_luz.emission_enabled = true
	mat_farol_luz.emission_texture = tex("window")
	mat_farol_luz.emission = Color(1.0, 0.62, 0.25)
	mat_farol_luz.emission_energy_multiplier = 0.4
	mat_ventana = StandardMaterial3D.new()
	mat_ventana.albedo_texture = tex("window")
	mat_ventana.emission_enabled = true
	mat_ventana.emission_texture = tex("window")
	mat_ventana.emission = Color(1.0, 0.6, 0.22)
	mat_ventana.emission_energy_multiplier = 1.25
	mat_agua = StandardMaterial3D.new()
	mat_agua.albedo_color = Color(0.16, 0.34, 0.48, 0.82)
	mat_agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_agua.roughness = 0.15
	mat_agua.metallic = 0.35
	mat_agua.uv1_scale = Vector3(6, 6, 6)
	mat_agua.albedo_texture = tex("water")

func tex(nombre: String) -> Texture2D:
	if not _texs.has(nombre):
		_texs[nombre] = load("res://textures/%s.png" % nombre)
	return _texs[nombre]

func mat(tex_nombre: String, tint := Color.WHITE, emis := Color.BLACK, e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if tex_nombre != "":
		m.albedo_texture = tex(tex_nombre)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.albedo_color = tint
	m.roughness = 0.92
	if e > 0.0:
		m.emission_enabled = true
		m.emission = emis
		m.emission_energy_multiplier = e
		if tex_nombre != "":
			m.emission_texture = tex(tex_nombre)
	return m

## Material de follaje con viento (shader propio, fase por objeto + reloj global).
func mat_follaje(tint := Color.WHITE) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/follaje_viento.gdshader")
	m.set_shader_parameter("albedo_texture", tex("leaves"))
	m.set_shader_parameter("tint", tint)
	return m

## Scatter reproducible con ruido (patrón GDQuest, MIT): planta árboles/rocas
## evitando los puntos libres (spawn, farol, puertas) con margen de 2.3 m.
func esparcir(tipo: String, cantidad: int, semilla: int, libres: Array,
		esc_min := 0.85, esc_max := 1.45) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	var ruido := FastNoiseLite.new()
	ruido.seed = semilla * 7 + 3
	ruido.frequency = 0.09
	var puestos := 0
	var intentos := 0
	while puestos < cantidad and intentos < cantidad * 14:
		intentos += 1
		var p := Vector3(rng.randf_range(-20.5, 20.5), 0, rng.randf_range(-14.5, 14.5))
		if ruido.get_noise_2d(p.x * 6.0, p.z * 6.0) < 0.02:
			continue
		var ok := true
		for l in libres:
			if Vector2(p.x, p.z).distance_to(Vector2((l as Vector3).x, (l as Vector3).z)) < 2.3:
				ok = false
				break
		if not ok:
			continue
		var esc := rng.randf_range(esc_min, esc_max)
		if tipo == "roca":
			roca(p, esc)
		else:
			arbol(p, tipo, esc)
		puestos += 1

func _estatico(padre: Node3D, forma: Shape3D, pos := Vector3.ZERO) -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = 1
	cuerpo.collision_mask = 0
	var col := CollisionShape3D.new()
	col.shape = forma
	col.position = pos
	cuerpo.add_child(col)
	padre.add_child(cuerpo)

func _caja_forma(tam: Vector3) -> BoxShape3D:
	var f := BoxShape3D.new()
	f.size = tam
	return f

# ------------------------------------------------------------------ básicos
func suelo(ancho: float, fondo: float, tex_nombre: String, tint: Color, rep := 10.0) -> void:
	var m := mat(tex_nombre, tint)
	m.uv1_scale = Vector3(rep, rep, rep)
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(ancho, fondo)
	plano.material = m
	mi.mesh = plano
	add_child(mi)
	# colisión del suelo: caja estática bajo el plano (el jugador camina sobre y=0)
	var g := Node3D.new()
	add_child(g)
	_estatico(g, _caja_forma(Vector3(ancho, 1.0, fondo)), Vector3(0, -0.5, 0))

func borde() -> void:
	var g := Node3D.new()
	add_child(g)
	var t := 1.0
	_estatico(g, _caja_forma(Vector3(ANCHO + 2 * t, 4, t)), Vector3(0, 2, -FONDO / 2 - t / 2))
	_estatico(g, _caja_forma(Vector3(ANCHO + 2 * t, 4, t)), Vector3(0, 2, FONDO / 2 + t / 2))
	_estatico(g, _caja_forma(Vector3(t, 4, FONDO)), Vector3(-ANCHO / 2 - t / 2, 2, 0))
	_estatico(g, _caja_forma(Vector3(t, 4, FONDO)), Vector3(ANCHO / 2 + t / 2, 2, 0))

func caja(pos: Vector3, tam: Vector3, material: Material, colision := true, ry := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	bm.material = material
	mi.mesh = bm
	mi.position = pos
	mi.rotation.y = ry
	add_child(mi)
	if colision:
		_estatico(mi, _caja_forma(tam))
	return mi

func cilindro(pos: Vector3, radio: float, altura: float, material: Material, colision := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radio
	cm.bottom_radius = radio
	cm.height = altura
	cm.radial_segments = 10
	cm.material = material
	mi.mesh = cm
	mi.position = pos
	add_child(mi)
	if colision:
		var f := CylinderShape3D.new()
		f.radius = radio
		f.height = altura
		_estatico(mi, f)
	return mi

func esfera(pos: Vector3, radio: float, material: Material, colision := false, aplastar := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radio
	sm.height = radio * 2.0
	sm.radial_segments = 12
	sm.rings = 8
	sm.material = material
	mi.mesh = sm
	mi.position = pos
	mi.scale.y = aplastar
	add_child(mi)
	if colision:
		var f := SphereShape3D.new()
		f.radius = radio
		_estatico(mi, f)
	return mi

func sombra_suave(pos: Vector3, radio: float) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0, 0, 0, 0.28)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radio * 2, radio * 2)
	pm.material = m
	mi.mesh = pm
	mi.position = pos + Vector3(0, 0.03, 0)
	add_child(mi)

func cartel(pos: Vector3, texto: String, ry := 0.0) -> void:
	var poste := cilindro(pos + Vector3(0, 0.5, 0), 0.05, 1.0, mat("wood", Color(0.7, 0.55, 0.4)), false)
	poste.rotation.y = ry
	var l := Label3D.new()
	l.text = texto
	l.font_size = 96
	l.pixel_size = 0.004
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(1, 0.95, 0.85)
	l.outline_size = 12
	l.outline_modulate = Color(0.15, 0.1, 0.05)
	l.position = pos + Vector3(0, 1.25, 0)
	add_child(l)

# ------------------------------------------------------------------ agua
func agua(pos: Vector3, ancho: float, fondo: float, tint: Color) -> MeshInstance3D:
	var m := mat_agua.duplicate() as StandardMaterial3D
	m.albedo_color = Color(tint.r, tint.g, tint.b, 0.82)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(ancho, fondo)
	pm.material = m
	mi.mesh = pm
	mi.position = pos
	mi.add_to_group("aguas")
	add_child(mi)
	return mi

# ------------------------------------------------------------------ casa
func casa(pos: Vector3, ry: float, pared_tint: Color, techo_tex: String, con_ventanas := true, variante := 0) -> void:
	var raiz := Node3D.new()
	raiz.position = pos
	raiz.rotation.y = ry
	# perfiles por variante (paso 6 del plan scout): misma casa, siluetas distintas
	match variante:
		1:
			raiz.scale = Vector3(0.88, 1.15, 1.0)
		2:
			raiz.scale = Vector3(1.18, 0.9, 1.05)
	add_child(raiz)
	var sub := Constructor.new()
	sub.name = "casa"
	raiz.add_child(sub)
	var pared := sub.mat("plaster", pared_tint)
	var vigas := sub.mat("wood", Color(0.55, 0.4, 0.28))
	# cuerpo 5.4 x 3.0 x 4.2 con colisión única
	sub.caja(Vector3(0, 1.5, 0), Vector3(5.4, 3.0, 4.2), pared, true)
	# vigas de entramado (decorativas, sin colisión)
	for sx in [-2.68, 2.68]:
		sub.caja(Vector3(sx, 1.5, 2.12), Vector3(0.28, 3.0, 0.06), vigas, false)
	sub.caja(Vector3(0, 2.95, 2.12), Vector3(5.4, 0.24, 0.06), vigas, false)
	sub.caja(Vector3(0, 1.45, 2.12), Vector3(5.4, 0.18, 0.06), vigas, false)
	# techo a dos aguas: dos losas inclinadas + gabletes
	var techo := sub.mat(techo_tex, Color.WHITE)
	techo.uv1_scale = Vector3(3, 2, 3)
	var l1 := sub.caja(Vector3(0, 3.85, -1.12), Vector3(6.1, 0.16, 2.9), techo, false)
	l1.rotation.x = deg_to_rad(38)
	var l2 := sub.caja(Vector3(0, 3.85, 1.12), Vector3(6.1, 0.16, 2.9), techo, false)
	l2.rotation.x = deg_to_rad(-38)
	var gm := ArrayMesh.new()
	var verts := PackedVector3Array([
		Vector3(-2.7, 3.0, -2.1), Vector3(2.7, 3.0, -2.1), Vector3(0, 4.62, -2.1),
		Vector3(-2.7, 3.0, 2.1), Vector3(0, 4.62, 2.1), Vector3(2.7, 3.0, 2.1)])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	gm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var gablete := MeshInstance3D.new()
	gablete.mesh = gm
	gablete.material_override = pared
	sub.add_child(gablete)
	# puerta
	sub.caja(Vector3(0, 1.0, 2.14), Vector3(1.0, 2.0, 0.08), sub.mat("wood", Color(0.8, 0.62, 0.42)), false)
	if con_ventanas:
		for wx in [-1.8, 1.8]:
			for wy in [1.05, 2.3]:
				var v := sub.caja(Vector3(wx, wy, 2.13), Vector3(0.72, 1.0, 0.05), sub.mat_ventana, false)
				v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# macetas bajo las ventanas bajas
		for wx in [-1.8, 1.8]:
			sub.caja(Vector3(wx, 0.42, 2.3), Vector3(0.9, 0.22, 0.3), sub.mat("wood", Color(0.6, 0.45, 0.3)), false)
			sub.esfera(Vector3(wx, 0.6, 2.3), 0.26, sub.mat("leaves", Color(0.85, 1.0, 0.8)), false, 0.7)

# ------------------------------------------------------------------ naturaleza
func arbol(pos: Vector3, tipo: String, esc := 1.0) -> void:
	var tronco_m := mat("wood", Color(0.62, 0.48, 0.34))
	match tipo:
		"pino", "nevado":
			cilindro(pos + Vector3(0, 0.7 * esc, 0), 0.16 * esc, 1.4 * esc, tronco_m, true)
			var verde := mat_follaje(Color(0.5, 0.78, 0.5) if tipo == "pino" else Color(0.62, 0.8, 0.66))
			for i in range(3):
				var cono := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.02
				cm.bottom_radius = (1.35 - i * 0.32) * esc
				cm.height = 1.5 * esc
				cm.radial_segments = 10
				cm.material = verde
				cono.mesh = cm
				cono.position = pos + Vector3(0, (1.6 + i * 0.85) * esc, 0)
				cono.add_to_group("copas")
				add_child(cono)
			if tipo == "nevado":
				esfera(pos + Vector3(0, 3.6 * esc, 0), 0.5 * esc, mat("", Color(0.92, 0.95, 1.0)), false, 0.5)
		"palma":
			var tronco := cilindro(pos + Vector3(0.25 * esc, 1.5 * esc, 0), 0.14 * esc, 3.0 * esc, tronco_m, true)
			tronco.rotation.z = deg_to_rad(-9)
			var hoja := mat_follaje(Color(0.75, 1.05, 0.6))
			for i in range(6):
				var a := TAU * i / 6.0
				var f := caja(pos + Vector3(0.5 * esc + cos(a) * 0.8 * esc, 3.15 * esc, sin(a) * 0.8 * esc),
					Vector3(1.7 * esc, 0.06, 0.4 * esc), hoja, false)
				f.rotation.y = -a
				f.rotation.z = deg_to_rad(-16)
				f.add_to_group("copas")
		"seco":
			cilindro(pos + Vector3(0, 1.0 * esc, 0), 0.15 * esc, 2.0 * esc, tronco_m, true)
			var r1 := caja(pos + Vector3(0.5 * esc, 2.3 * esc, 0), Vector3(1.3 * esc, 0.12, 0.12), tronco_m, false)
			r1.rotation.z = deg_to_rad(32)
			var r2 := caja(pos + Vector3(-0.45 * esc, 2.5 * esc, 0.2), Vector3(1.1 * esc, 0.1, 0.1), tronco_m, false)
			r2.rotation.z = deg_to_rad(-26)
		_:
			cilindro(pos + Vector3(0, 0.9 * esc, 0), 0.2 * esc, 1.8 * esc, tronco_m, true)
			var tint := Color(0.95, 1.05, 0.9)
			if tipo == "otoñal":
				tint = Color(1.35, 0.75, 0.4)
			elif tipo == "cerezo":
				tint = Color(1.3, 0.85, 0.95)
			var copa := mat_follaje(tint)
			esfera(pos + Vector3(0, 2.6 * esc, 0), 1.35 * esc, copa, false, 0.9).add_to_group("copas")
			esfera(pos + Vector3(0.8 * esc, 2.1 * esc, 0.3), 0.9 * esc, copa, false, 0.9).add_to_group("copas")
			esfera(pos + Vector3(-0.75 * esc, 2.2 * esc, -0.25), 0.85 * esc, copa, false, 0.9).add_to_group("copas")

func roca(pos: Vector3, esc: float, tint := Color(0.62, 0.6, 0.58)) -> void:
	var mi := esfera(pos + Vector3(0, 0.25 * esc, 0), 0.62 * esc, mat("stone_wall", tint), true, 0.62)
	mi.rotation.y = randf() * TAU

func cactus(pos: Vector3, esc := 1.0) -> void:
	var m := mat("", Color(0.35, 0.62, 0.35))
	cilindro(pos + Vector3(0, 0.9 * esc, 0), 0.26 * esc, 1.8 * esc, m, true)
	var b1 := cilindro(pos + Vector3(0.5 * esc, 1.15 * esc, 0), 0.15 * esc, 0.8 * esc, m, false)
	b1.rotation.z = 0.0
	cilindro(pos + Vector3(0.5 * esc, 0.8 * esc, 0), 0.15 * esc, 0.35 * esc, m, false).rotation.z = deg_to_rad(90)
	cilindro(pos + Vector3(-0.48 * esc, 1.35 * esc, 0), 0.13 * esc, 0.65 * esc, m, false)
	cilindro(pos + Vector3(-0.48 * esc, 1.05 * esc, 0), 0.13 * esc, 0.3 * esc, m, false).rotation.z = deg_to_rad(90)

func valla(pos: Vector3, ry: float, largo := 3.0) -> void:
	var raiz := Node3D.new()
	raiz.position = pos
	raiz.rotation.y = ry
	add_child(raiz)
	var sub := Constructor.new()
	raiz.add_child(sub)
	var m := sub.mat("wood", Color(0.75, 0.58, 0.4))
	var n := int(largo / 1.0)
	for i in range(n + 1):
		sub.caja(Vector3(-largo / 2 + i * 1.0, 0.45, 0), Vector3(0.12, 0.9, 0.12), m, false)
	sub.caja(Vector3(0, 0.68, 0), Vector3(largo, 0.1, 0.06), m, false)
	sub.caja(Vector3(0, 0.32, 0), Vector3(largo, 0.1, 0.06), m, false)
	_estatico(raiz, _caja_forma(Vector3(largo, 0.9, 0.24)), Vector3(0, 0.45, 0))

func hierba(pos: Vector3, n: int, radio: float, con_flores := false, rng_seed := 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var qm := QuadMesh.new()
	qm.size = Vector2(0.55, 0.5)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/hierba.gdshader")
	m.set_shader_parameter("tex", tex("flowers" if con_flores else "tuft"))
	qm.material = m
	mm.mesh = qm
	mm.instance_count = n * 2
	var idx := 0
	for i in range(n):
		var p := pos + Vector3(rng.randf_range(-radio, radio), 0, rng.randf_range(-radio, radio))
		for giro in [0.0, PI / 2.0]:
			var t := Transform3D(Basis(Vector3.UP, giro + rng.randf_range(-0.3, 0.3)),
				p + Vector3(0, 0.24, 0))
			mm.set_instance_transform(idx, t)
			idx += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)

# ------------------------------------------------------------------ farol y puerta (visuales)
func farol_visual(pos: Vector3) -> MeshInstance3D:
	var oscuro := mat("", Color(0.16, 0.16, 0.2))
	cilindro(pos + Vector3(0, 1.05, 0), 0.07, 2.1, oscuro, true)
	caja(pos + Vector3(0, 2.3, 0), Vector3(0.42, 0.52, 0.42), oscuro, false)
	var luz := caja(pos + Vector3(0, 2.3, 0), Vector3(0.3, 0.38, 0.3), mat_farol_apagado, false)
	luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	caja(pos + Vector3(0, 2.62, 0), Vector3(0.5, 0.08, 0.5), oscuro, false)
	return luz

func puerta_visual(pos: Vector3, ry: float, estilo: String, letrero: String) -> void:
	var raiz := Node3D.new()
	raiz.position = pos
	raiz.rotation.y = ry
	add_child(raiz)
	var sub := Constructor.new()
	raiz.add_child(sub)
	if estilo == "tronco":
		sub.cilindro(Vector3(-1.0, 1.3, 0), 0.22, 2.6, sub.mat("wood", Color(0.6, 0.46, 0.32)), true)
		sub.cilindro(Vector3(1.0, 1.3, 0), 0.22, 2.6, sub.mat("wood", Color(0.6, 0.46, 0.32)), true)
		sub.caja(Vector3(0, 2.75, 0), Vector3(2.6, 0.35, 0.5), sub.mat("leaves", Color(0.8, 1.0, 0.75)), false)
		sub.caja(Vector3(0, 1.05, 0), Vector3(1.5, 2.1, 0.1), sub.mat("wood", Color(0.72, 0.55, 0.38)), false)
	elif estilo == "casa":
		sub.caja(Vector3(-1.05, 1.5, 0), Vector3(0.35, 3.0, 0.5), sub.mat("plaster", Color(1, 0.97, 0.9)), true)
		sub.caja(Vector3(1.05, 1.5, 0), Vector3(0.35, 3.0, 0.5), sub.mat("plaster", Color(1, 0.97, 0.9)), true)
		var tej := sub.caja(Vector3(0, 3.15, 0), Vector3(2.9, 0.18, 0.9), sub.mat("roof_red", Color.WHITE), false)
		tej.rotation.x = 0.0
		sub.caja(Vector3(0, 1.05, 0), Vector3(1.5, 2.1, 0.1), sub.mat("wood", Color(0.66, 0.5, 0.34)), false)
	else:  # arco de piedra
		sub.caja(Vector3(-1.05, 1.4, 0), Vector3(0.55, 2.8, 0.7), sub.mat("stone_wall", Color(1.02, 1.0, 0.98)), true)
		sub.caja(Vector3(1.05, 1.4, 0), Vector3(0.55, 2.8, 0.7), sub.mat("stone_wall", Color(1.02, 1.0, 0.98)), true)
		sub.caja(Vector3(0, 2.95, 0), Vector3(2.7, 0.55, 0.7), sub.mat("stone_wall", Color(1.05, 1.02, 1.0)), false)
		var runa := sub.caja(Vector3(0, 2.95, 0.38), Vector3(0.34, 0.34, 0.06),
			sub.mat("", Color(0.4, 0.85, 1.0), Color(0.35, 0.8, 1.0), 1.4), false)
		runa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if letrero != "":
		var l := Label3D.new()
		l.text = letrero
		l.font_size = 110
		l.pixel_size = 0.0038
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.modulate = Color(1, 0.96, 0.86)
		l.outline_size = 14
		l.outline_modulate = Color(0.12, 0.08, 0.04)
		l.position = Vector3(0, 3.6, 0)
		sub.add_child(l)
