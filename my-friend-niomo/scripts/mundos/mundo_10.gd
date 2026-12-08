extends RefCounted
## MUNDO 10 — ACANTILADO DEL ALBA. Amanecer rosa-dorado sobre el mar: la
## hierba del acantilado al norte, el faro blanco como hito, y al sur el
## borde del acantilado con su valla y el mar abajo. El jugador no puede
## pasar de z≈8: valla + cajas del acantilado con colisión (+ guarda
## invisible sobre el borde, por si acaso) y borde() del mundo.

static func def() -> Dictionary:
	return {
		"id": 10, "nombre": "Acantilado del Alba", "semilla": 1010,
		"suelo_tex": "grass", "suelo_tint": Color(0.95, 1.05, 0.8), "suelo_rep": 13.0,
		"cielo_top": Color(0.45, 0.5, 0.75), "cielo_horizonte": Color(1.0, 0.7, 0.55),
		"sol_color": Color(1.0, 0.7, 0.5), "sol_energia": 1.05, "sol_rot": Vector3(-18, -55, 0),
		"niebla": Color(0.8, 0.65, 0.6), "niebla_ini": 25.0, "niebla_fin": 85.0,
		"ambiente_color": Color(0.58, 0.53, 0.5), "ambiente_e": 0.55,
		"clima": "ninguno",
		"spawn": Vector3(-14, 0, -8),
		"farol": Vector3(14, 0, 6),
		"puertas": [
			{"tag": "hub", "pos": Vector3(-18, 0, -11), "ry": 0.9, "estilo": "arco",
			 "destino": 1, "destino_tag": "m10", "letrero": "Aldea Serena"},
		],
	}

static func _camino(c, desde: Vector2, hasta: Vector2, ancho := 2.2) -> void:
	# losa plana de adoquín (sin colisión) entre dos puntos
	var d := hasta - desde
	var largo := d.length()
	var m = c.mat("cobble", Color(1.03, 1.0, 0.96))
	m.uv1_scale = Vector3(largo / 2.2, ancho / 2.2, 1)
	var losa = c.caja(Vector3((desde.x + hasta.x) / 2.0, 0.02, (desde.y + hasta.y) / 2.0),
		Vector3(largo, 0.04, ancho), m, false)
	losa.rotation.y = -atan2(d.y, d.x)

static func construir(c) -> void:
	# ---- EL MAR (abajo, más allá del borde sur)
	c.agua(Vector3(0, -1.4, 20), 60.0, 22.0, Color(0.35, 0.55, 0.7))

	# ---- CARA DEL ACANTILADO (z 8..10): fila de cajas de piedra altas,
	# centro y=-1.5, altura 3 -> la coronación queda a ras de suelo (y=0)
	var piedra = c.mat("stone_wall", Color(0.82, 0.76, 0.68))
	for i in range(8):
		var x := -19.25 + i * 5.5
		c.caja(Vector3(x, -1.5, 9.0), Vector3(5.5, 3.0, 2.0), piedra, true)
	# guarda invisible sobre el borde: nadie cae ni camina sobre el mar
	var mat_inv := StandardMaterial3D.new()
	mat_inv.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_inv.albedo_color = Color(0, 0, 0, 0)
	var guarda = c.caja(Vector3(0, 0.5, 8.15), Vector3(44.0, 1.0, 0.3), mat_inv, true)
	guarda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# ---- VALLA a lo largo del borde (z=7.6), con hueco junto al faro (x 12..17)
	c.valla(Vector3(-5.0, 0, 7.6), 0.0, 34.0)    # x -22..12
	c.valla(Vector3(19.5, 0, 7.6), 0.0, 5.0)     # x 17..22

	# ---- EL FARO (15.5, 0, 4.5): torre blanca con banda roja
	var fp := Vector3(15.5, 0, 4.5)
	var blanco = c.mat("plaster", Color(1.05, 1.03, 0.98))
	var rojo = c.mat("cloth_red", Color(0.9, 0.32, 0.26))
	var oscuro = c.mat("", Color(0.2, 0.2, 0.24))
	c.sombra_suave(fp, 1.8)
	c.cilindro(fp + Vector3(0, 2.3, 0), 1.15, 4.6, blanco, true)            # torre
	c.cilindro(fp + Vector3(0, 2.9, 0), 1.18, 0.95, rojo, false)            # banda roja
	c.cilindro(fp + Vector3(0, 4.72, 0), 1.38, 0.24, oscuro, false)         # galería
	var lampara = c.caja(fp + Vector3(0, 5.27, 0), Vector3(0.95, 0.85, 0.95), c.mat_ventana, false)
	lampara.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# tejado cónico oscuro (cono como los de los pinos del Constructor)
	var cono := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03
	cm.bottom_radius = 0.98
	cm.height = 0.85
	cm.radial_segments = 10
	cm.material = oscuro
	cono.mesh = cm
	cono.position = fp + Vector3(0, 6.12, 0)
	c.add_child(cono)
	# puerta del faro (cara norte) y ventanita hacia el mar
	c.caja(fp + Vector3(0, 0.9, -1.16), Vector3(0.7, 1.8, 0.06), c.mat("wood", Color(0.6, 0.45, 0.3)), false)
	var vent = c.caja(fp + Vector3(0, 3.55, 1.16), Vector3(0.5, 0.6, 0.05), c.mat_ventana, false)
	vent.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# ---- casita del farero
	c.casa(Vector3(8, 0, -4), -0.4, Color(1.02, 0.99, 0.94), "roof_blue")

	# ---- camino de adoquín: spawn -> este -> subida al faro
	_camino(c, Vector2(-14, -8), Vector2(12, -8))
	_camino(c, Vector2(12, -8), Vector2(14.8, 2.8))

	# ---- banco mirando al mar
	var madera = c.mat("wood", Color(0.72, 0.55, 0.38))
	c.caja(Vector3(4, 0.45, 6.8), Vector3(1.8, 0.09, 0.45), madera, true)
	c.caja(Vector3(4, 0.78, 6.56), Vector3(1.8, 0.5, 0.08), madera, true)

	# ---- vegetación: hierba al viento y dos árboles frondosos
	c.hierba(Vector3(0, 0, -4), 110, 16.0, false, 1001)
	c.arbol(Vector3(-6, 0, 2), "frondoso", 0.9)
	c.arbol(Vector3(-10, 0, -3), "frondoso", 0.9)

	# ---- rocas desperdigadas cerca del borde
	c.roca(Vector3(-16, 0, 5), 1.1)
	c.roca(Vector3(-8, 0, 6.5), 0.9)
	c.roca(Vector3(0.5, 0, 7.0), 0.7)
	c.roca(Vector3(11, 0, 6.9), 0.65)
	c.roca(Vector3(20, 0, 6), 0.8)
	c.roca(Vector3(-2, 0, -10), 0.8)
