extends RefCounted
## MUNDO 4 — NIEVE ALTA. Mundo nevado luminoso: pinos nevados, cabaña
## acogedora, estanque helado y un MUÑECO DE NIEVE como hito del mundo.
## Sin hierba: solo nieve, destellos de hielo y caminos de nieve pisada.

static func def() -> Dictionary:
	return {
		"id": 4, "nombre": "Nieve Alta", "semilla": 404,
		"suelo_tex": "grass", "suelo_tint": Color(1.12, 1.18, 1.35), "suelo_rep": 14.0,
		"cielo_top": Color(0.55, 0.65, 0.85), "cielo_horizonte": Color(0.85, 0.9, 1.0),
		"sol_color": Color(0.95, 0.98, 1.05), "sol_energia": 1.0, "sol_rot": Vector3(-48, -20, 0),
		"niebla": Color(0.85, 0.9, 0.98), "niebla_ini": 20.0, "niebla_fin": 65.0,
		"ambiente_color": Color(0.65, 0.7, 0.8), "ambiente_e": 0.6,
		"clima": "nieve",
		"spawn": Vector3(0, 0, 12),
		"farol": Vector3(7, 0, -2),
		"troll": true,
		"escondites": [Vector3(-14, 0, 6), Vector3(12, 0, -12), Vector3(0, 0, -13.8)],
		"siesta": Vector3(-17.5, 0, -6.5),
		"patrulla": [Vector3(2, 0, -6), Vector3(10, 0, 2), Vector3(-4, 0, 4), Vector3(-10, 0, -4)],
		"puertas": [
			{"tag": "hub", "pos": Vector3(-3, 0, 13.8), "ry": 0.0, "estilo": "casa",
				"destino": 1, "destino_tag": "m04", "letrero": "Aldea Serena"},
			{"tag": "montana", "pos": Vector3(18, 0, -10), "ry": -0.7, "estilo": "arco",
				"destino": 6, "destino_tag": "nieve", "letrero": "Montaña Gris"},
		],
	}

static func _camino(c, pos: Vector3, tam: Vector3) -> void:
	# nieve pisada: caja plana SOLO visual (sin colisión), adoquín hielo claro
	c.caja(pos, tam, c.mat("cobble", Color(1.22, 1.28, 1.45)), false)

static func construir(c) -> void:
	# ---- caminos de nieve pisada (spawn -> cabaña / farol / muñeco)
	_camino(c, Vector3(-2, 0.02, 3.5), Vector3(2.2, 0.04, 17.0))   # spawn -> norte
	_camino(c, Vector3(-5, 0.02, -5), Vector3(6.0, 0.04, 2.0))      # desvío -> cabaña
	_camino(c, Vector3(6.5, 0.02, 11.5), Vector3(13.0, 0.04, 1.8))  # spawn -> este (bordea el estanque)
	_camino(c, Vector3(13, 0.02, 4.5), Vector3(1.8, 0.04, 12.2))    # este -> farol
	_camino(c, Vector3(11.5, 0.02, -2), Vector3(3.0, 0.04, 1.8))    # llegada al farol (a 3 m, claro)

	# ---- cabaña acogedora
	c.casa(Vector3(-9, 0, -8), 0.12, Color(1.05, 1.02, 0.98), "roof_red")
	# pila de leña junto a la cabaña (4 troncos tumbados y apilados)
	var lena = c.mat("wood", Color(0.72, 0.55, 0.38))
	for datos in [[Vector3(-4.8, 0.24, -9.35), 0.0], [Vector3(-4.8, 0.24, -8.85), 0.0],
			[Vector3(-4.8, 0.24, -8.35), 0.0], [Vector3(-4.8, 0.66, -8.85), 0.0]]:
		var tronco = c.cilindro(datos[0], 0.22, 1.4, lena, true)
		tronco.rotation.z = deg_to_rad(90)

	# ---- estanque helado (agua clara casi opaca) + destellos de hielo
	c.agua(Vector3(6, 0.03, 7), 11, 6, Color(0.75, 0.85, 0.95))
	var destello = c.mat("", Color(1.0, 1.0, 1.0), Color(0.8, 0.9, 1.0), 0.6)
	for p in [Vector3(3, 0.06, 6), Vector3(6, 0.06, 8.5), Vector3(8.5, 0.06, 5.5),
			Vector3(10, 0.06, 8), Vector3(4.5, 0.06, 9), Vector3(9, 0.06, 9.3),
			Vector3(1.8, 0.06, 8.2)]:
		c.esfera(p, 0.18, destello, false, 0.25)

	# ---- MUÑECO DE NIEVE (hito) en (2.5, 0, 3), mirando a cámara (+Z)
	var nieve = c.mat("", Color(0.95, 0.97, 1.0))
	c.sombra_suave(Vector3(2.5, 0, 3), 0.7)
	c.esfera(Vector3(2.5, 0.4, 3), 0.55, nieve, true, 0.85)    # base
	c.esfera(Vector3(2.5, 1.15, 3), 0.38, nieve, false, 0.95)  # cabeza
	var carbon = c.mat("", Color(0.08, 0.08, 0.1))
	c.esfera(Vector3(2.35, 1.3, 3.32), 0.045, carbon, false)  # ojo izq.
	c.esfera(Vector3(2.65, 1.3, 3.32), 0.045, carbon, false)  # ojo der.
	c.esfera(Vector3(2.5, 0.62, 3.5), 0.05, carbon, false)    # botones
	c.esfera(Vector3(2.5, 0.38, 3.55), 0.05, carbon, false)
	var nariz = c.cilindro(Vector3(2.5, 1.18, 3.42), 0.05, 0.42,
		c.mat("", Color(1.0, 0.5, 0.12)), false)               # zanahoria
	nariz.rotation.x = deg_to_rad(90)
	var palo = c.mat("wood", Color(0.5, 0.38, 0.26))
	var brazo_i = c.caja(Vector3(1.9, 0.88, 3), Vector3(0.95, 0.07, 0.07), palo, false)
	brazo_i.rotation.z = deg_to_rad(38)
	var brazo_d = c.caja(Vector3(3.1, 0.88, 3), Vector3(0.95, 0.07, 0.07), palo, false)
	brazo_d.rotation.z = deg_to_rad(-38)

	# ---- pinos nevados por los bordes (zona central libre para jugar)
	for datos in [[Vector3(-20, 0, -14), 1.3], [Vector3(-15, 0, -14.5), 1.05],
			[Vector3(-5, 0, -14.5), 1.2], [Vector3(4, 0, -14.5), 0.95],
			[Vector3(12, 0, -14.5), 1.25], [Vector3(20.5, 0, -14), 1.1],
			[Vector3(-20.5, 0, -5), 1.0], [Vector3(-20.5, 0, 4), 1.35],
			[Vector3(-20.5, 0, 12), 1.1], [Vector3(20.5, 0, 3), 1.2],
			[Vector3(20.5, 0, 12), 1.0], [Vector3(14, 0, 14), 1.15],
			[Vector3(-14, 0, 14), 0.9]]:
		c.arbol(datos[0], "nevado", datos[1])

	# ---- ÁRBOLES HUECOS (escondites contra el trol): tronco ancho con un
	# hueco oscuro en la cara sur; el jugador se mete en el hueco (área en juego.gd)
	var tronco_h = c.mat("wood", Color(0.42, 0.32, 0.22))
	var hueco_m = c.mat("", Color(0.05, 0.04, 0.03))
	var rama = c.mat("wood", Color(0.38, 0.3, 0.2))
	for hp in [Vector3(-14, 0, 6), Vector3(12, 0, -12), Vector3(0, 0, -13.8)]:
		c.cilindro(hp + Vector3(0, 1.5, 0), 0.58, 3.0, tronco_h, true)
		c.cilindro(hp + Vector3(0, 2.9, 0), 0.4, 0.5, tronco_h, false)
		var hueco = c.cilindro(hp + Vector3(0, 0.85, 0.5), 0.34, 0.18, hueco_m, false)
		hueco.rotation.x = deg_to_rad(90)
		var r1 = c.caja(hp + Vector3(0.55, 2.6, 0), Vector3(1.1, 0.09, 0.09), rama, false)
		r1.rotation.z = deg_to_rad(28)
		var r2 = c.caja(hp + Vector3(-0.5, 2.35, 0), Vector3(0.95, 0.08, 0.08), rama, false)
		r2.rotation.z = deg_to_rad(-24)
		c.esfera(hp + Vector3(0, 3.25, 0), 0.55, c.mat("", Color(0.93, 0.96, 1.0)), false, 0.5)
	# pino grande de la siesta del trol (marca visual del rincón de dormir)
	c.arbol(Vector3(-18.5, 0, -8), "nevado", 1.6)

	# ---- montículos de nieve (esferas aplastadas; dos con colisión)
	var mont = c.mat("", Color(0.93, 0.96, 1.0))
	c.esfera(Vector3(-16, 0, -1), 1.1, mont, true, 0.4)
	c.esfera(Vector3(13, 0, -7), 1.2, mont, true, 0.4)
	c.esfera(Vector3(-3, 0, -12), 0.9, mont, false, 0.4)
	c.esfera(Vector3(16, 0, 6.5), 0.9, mont, false, 0.4)
	c.esfera(Vector3(-17, 0, 8), 1.3, mont, false, 0.4)
	c.esfera(Vector3(15.5, 0, 12.5), 1.0, mont, false, 0.4)
	c.esfera(Vector3(-12.5, 0, 2), 0.8, mont, false, 0.4)
	c.esfera(Vector3(4, 0, -13), 0.7, mont, false, 0.4)
