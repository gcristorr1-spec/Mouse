extends RefCounted
## MUNDO 3 — PLAYA SERENA. Playa al atardecer: cielo dorado, arena pálida,
## mar turquesa al borde SUR, palmeras, muelle de madera y un faro como hito.
## Sin lluvia. El farol queda en la arena, en la base del muelle.

static func def() -> Dictionary:
	return {
		"id": 3, "nombre": "Playa Serena", "semilla": 303,
		"suelo_tex": "dirt", "suelo_tint": Color(1.25, 1.1, 0.8), "suelo_rep": 12.0,
		"cielo_top": Color(0.35, 0.4, 0.66), "cielo_horizonte": Color(1.0, 0.55, 0.3),
		"sol_color": Color(1.0, 0.6, 0.35), "sol_energia": 1.1, "sol_rot": Vector3(-24, -40, 0),
		"niebla": Color(0.85, 0.65, 0.5), "niebla_ini": 26.0, "niebla_fin": 80.0,
		"ambiente_color": Color(0.6, 0.5, 0.45), "ambiente_e": 0.5,
		"clima": "ninguno",
		"spawn": Vector3(-8, 0, -6),
		"farol": Vector3(10, 0, 6),
		"puertas": [
			{"tag": "hub", "pos": Vector3(-14, 0, -11), "ry": 0.3, "estilo": "tronco",
			 "destino": 1, "destino_tag": "m03", "letrero": "Aldea Serena"},
			{"tag": "lago", "pos": Vector3(19, 0, -4), "ry": -1.2, "estilo": "tronco",
			 "destino": 7, "destino_tag": "playa", "letrero": "Lago de Niebla"},
		],
	}

static func construir(c) -> void:
	var madera = c.mat("wood", Color(0.85, 0.68, 0.45))
	var madera_oscura = c.mat("wood", Color(0.62, 0.47, 0.3))

	# ---- mar turquesa al borde sur (z 7..16) y franja de arena húmeda
	c.agua(Vector3(0, 0.03, 11.5), 44.0, 9.0, Color(0.3, 0.65, 0.75))
	# arena mojada: lámina plana fina, más oscura, SIN colisión
	c.caja(Vector3(0, 0.02, 6.8), Vector3(44.0, 0.04, 2.0),
		c.mat("dirt", Color(0.92, 0.8, 0.6)), false)

	# ---- muelle de madera: de (10,0,7) a (10,0,12), cubierta a y=0.40
	# rampa de acceso desde la arena (el farol queda en la arena, junto a la base)
	var rampa = c.caja(Vector3(10, 0.19, 6.9), Vector3(3.2, 0.14, 1.9), madera, true)
	rampa.rotation.x = deg_to_rad(14)
	# tablones de la cubierta, CON colisión (caminable)
	for i in range(6):
		c.caja(Vector3(10, 0.32, 7.6 + i * 0.92), Vector3(3.2, 0.16, 0.86), madera, true)
	# plataforma final un poco más ancha
	c.caja(Vector3(10, 0.32, 12.95), Vector3(3.8, 0.16, 0.85), madera, true)
	# postes que se hunden en el agua (bajo la cubierta, sin colisión)
	for px in [8.55, 11.45]:
		for pz in [7.8, 9.9, 12.0]:
			c.cilindro(Vector3(px, -0.05, pz), 0.12, 0.8, madera_oscura, false)
	# barandas laterales: barra superior CON colisión para no caer al agua
	for px in [8.48, 11.52]:
		c.caja(Vector3(px, 0.92, 9.9), Vector3(0.1, 0.1, 5.8), madera_oscura, true)
		c.caja(Vector3(px, 0.58, 9.9), Vector3(0.08, 0.08, 5.8), madera_oscura, false)
		for pz in [7.6, 9.9, 12.2]:
			c.caja(Vector3(px, 0.68, pz), Vector3(0.1, 0.58, 0.1), madera_oscura, false)

	# ---- faro en (-17,0,4): torre blanca con bandas rojas y luz cálida
	var torre_m = c.mat("plaster", Color(1.06, 1.03, 0.98))
	var banda_m = c.mat("", Color(0.85, 0.3, 0.25))
	c.cilindro(Vector3(-17, 2.1, 4), 1.1, 4.2, torre_m, true)
	c.cilindro(Vector3(-17, 1.35, 4), 1.12, 0.7, banda_m, false)
	c.cilindro(Vector3(-17, 3.05, 4), 1.12, 0.7, banda_m, false)
	# cabina de luz con el material de ventana emisiva del Constructor
	var luz = c.caja(Vector3(-17, 4.55, 4), Vector3(0.72, 0.68, 0.72), c.mat_ventana, false)
	luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# tejadillo: cúpula aplanada roja sobre la cabina
	c.esfera(Vector3(-17, 5.05, 4), 0.82, banda_m, false, 0.62)
	c.sombra_suave(Vector3(-17, 0, 4), 1.7)
	c.roca(Vector3(-19.6, 0, 6.8), 0.8)
	c.roca(Vector3(-14.6, 0, 6.6), 0.55)

	# ---- cabaña de playa al fondo (lejos del spawn y de las puertas)
	c.casa(Vector3(13, 0, -11.5), -0.15, Color(1.05, 1.0, 0.9), "roof_dark")

	# ---- 7 palmeras sobre la arena (nunca en el agua ni en los claros)
	c.arbol(Vector3(-12, 0, 2), "palma", 1.1)
	c.arbol(Vector3(-3, 0, 4.5), "palma", 0.95)
	c.arbol(Vector3(4, 0, 1), "palma", 1.0)
	c.arbol(Vector3(15, 0, 3), "palma", 1.05)
	c.arbol(Vector3(-19, 0, -6), "palma", 0.9)
	c.arbol(Vector3(6, 0, -11), "palma", 1.15)
	c.arbol(Vector3(-18, 0, -12), "palma", 0.9)

	# ---- conchas y estrellas de mar: esferas diminutas y planas sobre la arena
	var rosa = c.mat("", Color(1.15, 0.78, 0.78))
	var crema = c.mat("", Color(1.1, 1.0, 0.85))
	var naranja = c.mat("", Color(1.2, 0.65, 0.35))
	var conchas := [
		[Vector3(-14, 0, 5.4), rosa], [Vector3(-9.5, 0, 3.6), crema],
		[Vector3(-1.5, 0, 5.7), naranja], [Vector3(3.2, 0, 5.1), rosa],
		[Vector3(6.8, 0, 4.0), crema], [Vector3(13.5, 0, 5.5), naranja],
		[Vector3(18, 0, 2.2), rosa], [Vector3(-5.5, 0, 1.2), crema],
		[Vector3(12, 0, 0.2), rosa],
	]
	for par in conchas:
		var p: Vector3 = par[0]
		c.esfera(p + Vector3(0, 0.05, 0), 0.16, par[1], false, 0.35)

	# ---- hierba escasa hacia el fondo y valla a tramos en el borde trasero
	c.hierba(Vector3(-4, 0, -8), 25, 8.0, false, 31)
	c.valla(Vector3(-18.5, 0, -15.2), 0.0, 6.0)
	c.valla(Vector3(-9, 0, -15.2), 0.0, 7.0)
	c.valla(Vector3(0, 0, -15.2), 0.0, 6.0)
	c.valla(Vector3(9, 0, -15.2), 0.0, 7.0)
	c.valla(Vector3(18, 0, -15.2), 0.0, 6.0)
