extends RefCounted
## MUNDO 6 — MONTAÑA GRIS. Montaña rocosa y fría bajo niebla densa: peñascos
## por todas partes, un sendero de adoquín entre las rocas y, al fondo, la
## torre de piedra en ruinas donde espera la llama.

static func def() -> Dictionary:
	return {
		"id": 6, "nombre": "Montaña Gris", "semilla": 606,
		"suelo_tex": "cobble", "suelo_tint": Color(0.75, 0.78, 0.85), "suelo_rep": 13.0,
		"cielo_top": Color(0.4, 0.45, 0.55), "cielo_horizonte": Color(0.62, 0.66, 0.72),
		"sol_color": Color(0.8, 0.85, 0.95), "sol_energia": 0.65, "sol_rot": Vector3(-36, -15, 0),
		"niebla": Color(0.6, 0.65, 0.72), "niebla_ini": 8.0, "niebla_fin": 34.0,
		"ambiente_color": Color(0.5, 0.53, 0.6), "ambiente_e": 0.5,
		"clima": "ninguno",
		"spawn": Vector3(0, 0, 12.5),
		"farol": Vector3(0, 0, -11),
		"puertas": [
			{"tag": "hub", "pos": Vector3(-6, 0, 13.8), "ry": 0.0, "estilo": "arco",
				"destino": 1, "destino_tag": "m06", "letrero": "Aldea Serena"},
			{"tag": "nieve", "pos": Vector3(16, 0, 10), "ry": 2.6, "estilo": "arco",
				"destino": 4, "destino_tag": "montana", "letrero": "Nieve Alta"},
		],
	}

static func _tramo(c, x: float, z: float, largo: float, ry: float, m: Material) -> void:
	# Losa plana de adoquín oscuro (sin colisión): un tramo del sendero.
	c.caja(Vector3(x, 0.02, z), Vector3(2.6, 0.04, largo), m, false, ry)

static func construir(c) -> void:
	var piedra: Material = c.mat("stone_wall", Color(0.68, 0.7, 0.76))
	var camino_m: StandardMaterial3D = c.mat("cobble", Color(0.52, 0.54, 0.6))
	camino_m.uv1_scale = Vector3(2, 2, 1)

	# ---- sendero serpenteante: spawn (z 12) -> torre (z -10), entre peñascos.
	# Queda dentro del corredor central x ∈ [-1.5, 1.5], siempre transitable.
	_tramo(c, 0.2, 9.6, 4.6, 0.05, camino_m)
	_tramo(c, -0.3, 5.2, 4.6, -0.06, camino_m)
	_tramo(c, 0.3, 0.8, 4.6, 0.05, camino_m)
	_tramo(c, -0.2, -3.6, 4.6, -0.05, camino_m)
	_tramo(c, 0.2, -8.0, 4.6, 0.04, camino_m)
	_tramo(c, 0.0, -10.4, 1.6, 0.0, camino_m)

	# ---- torre en ruinas en (0, 0, -12.5), DETRÁS del farol (0, 0, -11).
	# Anillo roto de 5 lienzos de piedra (radio ~2.2): el frente queda abierto
	# y derruido hacia el farol, así nada invade su claro de 2 m.
	c.caja(Vector3(0, 1.8, -14.6), Vector3(4.4, 3.6, 0.6), piedra, true, 0.0)        # fondo, el más alto
	c.caja(Vector3(-2.2, 1.5, -13.4), Vector3(0.6, 3.0, 2.4), piedra, true, 0.35)    # lienzo izquierdo
	c.caja(Vector3(2.2, 1.35, -13.4), Vector3(0.6, 2.7, 2.4), piedra, true, -0.35)   # lienzo derecho
	c.caja(Vector3(-2.2, 0.6, -11.6), Vector3(0.6, 1.2, 1.6), piedra, true, 0.15)    # lado roto, bajo
	c.caja(Vector3(2.2, 1.1, -11.8), Vector3(0.6, 2.2, 1.8), piedra, true, -0.15)    # lienzo derecho frontal
	# escombros dentro de la torre
	c.roca(Vector3(0.9, 0, -13.2), 0.6, Color(0.6, 0.62, 0.68))
	c.roca(Vector3(-1.0, 0, -13.9), 0.5, Color(0.55, 0.57, 0.63))
	c.roca(Vector3(0.0, 0, -14.0), 0.45, Color(0.66, 0.68, 0.73))
	c.roca(Vector3(-0.6, 0, -13.4), 0.4, Color(0.58, 0.6, 0.66))

	# ---- laberinto de peñascos: 14 rocas grandes a ambos lados del sendero.
	# Todas con |x| >= 3.4 para dejar libre el corredor x ∈ [-1.5, 1.5]
	# (paso >= 2.4 m) desde z 12 hasta z -10.
	c.roca(Vector3(-3.6, 0, 8.5), 1.8, Color(0.58, 0.6, 0.66))
	c.roca(Vector3(3.8, 0, 7.8), 2.0, Color(0.65, 0.67, 0.72))
	c.roca(Vector3(-4.2, 0, 4.5), 1.5, Color(0.55, 0.57, 0.62))
	c.roca(Vector3(4.0, 0, 3.2), 2.4, Color(0.7, 0.72, 0.77))
	c.roca(Vector3(-3.4, 0, 0.5), 1.3, Color(0.62, 0.64, 0.69))
	c.roca(Vector3(3.6, 0, -0.8), 1.6, Color(0.52, 0.54, 0.6))
	c.roca(Vector3(-4.5, 0, -3.5), 2.2, Color(0.68, 0.7, 0.75))
	c.roca(Vector3(4.4, 0, -4.2), 1.9, Color(0.6, 0.62, 0.67))
	c.roca(Vector3(-3.8, 0, -7.0), 1.4, Color(0.57, 0.59, 0.65))
	c.roca(Vector3(3.5, 0, -7.8), 2.1, Color(0.66, 0.68, 0.73))
	c.roca(Vector3(-6.5, 0, 9.8), 1.6, Color(0.63, 0.65, 0.7))
	c.roca(Vector3(6.2, 0, 11.2), 1.7, Color(0.59, 0.61, 0.67))
	c.roca(Vector3(-7.2, 0, -1.2), 2.3, Color(0.69, 0.71, 0.76))
	c.roca(Vector3(7.8, 0, -2.8), 1.9, Color(0.56, 0.58, 0.64))

	# ---- mojón de piedra (cairn) junto al sendero, a mitad de camino:
	# 3 rocas pequeñas apiladas como hito, al borde del corredor (x 2.0).
	c.roca(Vector3(2.0, 0, 2.0), 0.55, Color(0.64, 0.66, 0.71))
	c.roca(Vector3(2.0, 0.55, 2.0), 0.42, Color(0.6, 0.62, 0.68))
	c.roca(Vector3(2.05, 0.95, 2.0), 0.3, Color(0.67, 0.69, 0.74))

	# ---- riscos de borde: filas de rocas grandes pegadas a ambos lados (x ±20)
	var escs := [2.4, 2.0, 2.6, 2.2, 2.8, 2.1, 2.5]
	var grises := [0.6, 0.66, 0.55, 0.7, 0.62, 0.58, 0.68]
	for i in range(7):
		var g: float = grises[i]
		var tint := Color(g, g + 0.02, g + 0.07)
		c.roca(Vector3(-20.2, 0, -14.0 + i * 4.6), escs[i], tint)
		c.roca(Vector3(20.2, 0, -11.7 + i * 4.6), escs[(i + 3) % 7], tint)

	# ---- vegetación escasa y fría: 6 pinos en los laterales y 2 árboles secos
	c.arbol(Vector3(-9, 0, -8), "pino", 1.15)
	c.arbol(Vector3(9, 0, -9), "pino", 1.0)
	c.arbol(Vector3(-11, 0, 3), "pino", 0.9)
	c.arbol(Vector3(11, 0, 0), "pino", 1.2)
	c.arbol(Vector3(-13, 0, -12), "pino", 1.05)
	c.arbol(Vector3(13, 0, 6.5), "pino", 0.95)
	c.arbol(Vector3(-6, 0, -5.5), "seco", 1.1)
	c.arbol(Vector3(7, 0, -6.5), "seco", 0.95)
