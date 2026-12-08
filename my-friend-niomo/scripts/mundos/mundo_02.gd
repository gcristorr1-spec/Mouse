extends RefCounted
## MUNDO 2 — BOSQUE VERDE. Bosque vivo verde profundo bajo lluvia ligera,
## dosel denso y un árbol GIGANTE como hito. Sendero en S desde la entrada
## (z=12) hasta el claro del farol y el árbol gigante.

static func def() -> Dictionary:
	return {
		"id": 2, "nombre": "Bosque Verde", "semilla": 202,
		"suelo_tex": "grass", "suelo_tint": Color(0.55, 0.85, 0.5), "suelo_rep": 14.0,
		"cielo_top": Color(0.3, 0.45, 0.5), "cielo_horizonte": Color(0.65, 0.8, 0.6),
		"sol_color": Color(0.9, 1.0, 0.85), "sol_energia": 0.8, "sol_rot": Vector3(-42, -25, 0),
		"niebla": Color(0.55, 0.7, 0.55), "niebla_ini": 16.0, "niebla_fin": 55.0,
		"ambiente_color": Color(0.45, 0.6, 0.45), "ambiente_e": 0.5,
		"clima": "lluvia",
		"spawn": Vector3(0, 0, 12),
		"farol": Vector3(-5, 0, -4),
		"puertas": [
			{"tag": "hub", "pos": Vector3(0, 0, 13.8), "ry": 0.0, "estilo": "tronco",
			 "destino": 1, "destino_tag": "m02", "letrero": "Aldea Serena"},
		],
	}

static func _seta(c, pos: Vector3) -> void:
	# tallo blanco diminuto + sombrero rojo (sin colisión: detalle del suelo)
	c.cilindro(pos + Vector3(0, 0.09, 0), 0.06, 0.18, c.mat("", Color(1.0, 1.0, 0.95)), false)
	c.esfera(pos + Vector3(0, 0.22, 0), 0.15, c.mat("", Color(1.4, 0.5, 0.4)), false, 0.6)

static func _arbusto(c, pos: Vector3) -> void:
	c.esfera(pos + Vector3(0, 0.42, 0), 0.62, c.mat("leaves", Color(0.6, 0.95, 0.6)), true, 0.75)
	c.esfera(pos + Vector3(0.55, 0.3, 0.3), 0.42, c.mat("leaves", Color(0.55, 0.9, 0.55)), false, 0.75)

static func construir(c) -> void:
	# ---- ÁRBOL GIGANTE (hito del mundo) + anillo de 6 rocas pequeñas
	c.arbol(Vector3(-5, 0, -9), "frondoso", 2.3)
	var anillo := [Vector3(-1.8, 0, -9), Vector3(-3.4, 0, -6.2), Vector3(-6.6, 0, -6.2),
		Vector3(-8.2, 0, -9), Vector3(-6.6, 0, -11.8), Vector3(-3.4, 0, -11.8)]
	for p in anillo:
		c.roca(p, 0.55, Color(0.5, 0.58, 0.5))

	# ---- bosque denso: 17 frondosos más, dejando libre el sendero en S
	# (spawn 0,12 -> 1.5,9 -> -1,6 -> -3,2 -> farol -5,-4 -> gigante -5,-9)
	# y los claros de 2 m en spawn, farol y puerta.
	var bosque := [
		[Vector3(-12, 0, -12), 1.4], [Vector3(-16, 0, -6), 1.2],
		[Vector3(-18, 0, 2), 1.5], [Vector3(-14, 0, 8), 1.1],
		[Vector3(-9, 0, 12), 1.3], [Vector3(8, 0, 10), 1.0],
		[Vector3(14, 0, 6), 1.4], [Vector3(18, 0, 0), 1.2],
		[Vector3(15, 0, -8), 1.5], [Vector3(10, 0, -13), 1.1],
		[Vector3(3, 0, -13), 1.3], [Vector3(-13, 0, -14), 0.9],
		[Vector3(19, 0, -13), 1.3], [Vector3(7, 0, -6), 1.2],
		[Vector3(-18, 0, -13), 1.0], [Vector3(12, 0, 13), 0.9],
		[Vector3(-9, 0, 3), 1.0]]
	for t in bosque:
		c.arbol(t[0], "frondoso", t[1])

	# ---- sendero de piedras de paso (planas, gris verdosas, alternas
	# para no bloquear el centro del paso) a lo largo de la S
	var piedras := [Vector3(0.6, 0, 10), Vector3(-0.5, 0, 8), Vector3(0.5, 0, 6),
		Vector3(-1.2, 0, 3.5), Vector3(-2.8, 0, 1), Vector3(-4.2, 0, -2),
		Vector3(-5, 0, -6.5)]
	for p in piedras:
		c.roca(p, 0.5, Color(0.55, 0.65, 0.55))

	# ---- tronco caído al este del sendero
	var tronco = c.cilindro(Vector3(6, 0.35, 2), 0.35, 3.2, c.mat("wood", Color(0.6, 0.46, 0.32)), true)
	tronco.rotation.z = deg_to_rad(90)

	# ---- arbustos en grupos, fuera del sendero y de los claros
	for p in [Vector3(-11, 0, -2.5), Vector3(9.5, 0, -2), Vector3(11, 0, 10.5),
			Vector3(-2, 0, -13.5), Vector3(17, 0, 10), Vector3(-16, 0, 12),
			Vector3(13, 0, -3), Vector3(-12, 0, 5.5)]:
		_arbusto(c, p)

	# ---- setas junto a 3 árboles (sombrero rojo sobre tallo blanco)
	for base in [Vector3(-12, 0, -12), Vector3(14, 0, 6), Vector3(-18, 0, 2)]:
		_seta(c, base + Vector3(0.9, 0, 0.4))
		_seta(c, base + Vector3(-0.7, 0, 0.8))
		_seta(c, base + Vector3(0.3, 0, -0.9))

	# ---- hierba densa del sotobosque + parches con flores
	c.hierba(Vector3(0, 0, 2), 70, 12.0, false, 21)
	c.hierba(Vector3(-11, 0, -8), 26, 4.5, true, 22)
	c.hierba(Vector3(11, 0, 3), 26, 4.5, true, 23)
