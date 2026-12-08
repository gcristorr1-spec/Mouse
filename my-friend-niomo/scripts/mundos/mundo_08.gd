extends RefCounted
## MUNDO 8 — BOSQUE OTOÑAL. Bosque de copas naranjas y rojas con hojas
## cayendo en el aire (clima "hojas"), suelo de hojarasca, un árbol otoñal
## GIGANTE y un huerto de calabazas con espantapájaros como hitos.

static func def() -> Dictionary:
	return {
		"id": 8, "nombre": "Bosque Otoñal", "semilla": 808,
		"suelo_tex": "grass", "suelo_tint": Color(1.05, 0.8, 0.5), "suelo_rep": 14.0,
		"cielo_top": Color(0.45, 0.5, 0.7), "cielo_horizonte": Color(0.95, 0.7, 0.45),
		"sol_color": Color(1.0, 0.75, 0.5), "sol_energia": 1.0, "sol_rot": Vector3(-34, -28, 0),
		"niebla": Color(0.75, 0.62, 0.5), "niebla_ini": 18.0, "niebla_fin": 58.0,
		"ambiente_color": Color(0.58, 0.5, 0.45), "ambiente_e": 0.5,
		"clima": "hojas",
		"spawn": Vector3(0, 0, 12),
		"farol": Vector3(8, 0, -6),
		"puertas": [
			{"tag": "hub", "pos": Vector3(-4, 0, 13.8), "ry": 0.0, "estilo": "tronco",
			 "destino": 1, "destino_tag": "m08", "letrero": "Aldea Serena"},
		],
	}

static func construir(c) -> void:
	# ---- ÁRBOL GIGANTE otoñal (-8,-8) con anillo de hojas caídas
	c.arbol(Vector3(-8, 0, -8), "otoñal", 2.2)
	var hoja1 = c.mat("", Color(1.4, 0.7, 0.3))
	var hoja2 = c.mat("", Color(1.3, 0.55, 0.25))
	var hoja3 = c.mat("", Color(1.45, 0.85, 0.35))
	var anillo := [hoja1, hoja2, hoja3, hoja2]
	for i in range(8):
		var a := TAU * i / 8.0
		var dist := 2.3 + (i % 3) * 0.45
		var r := 0.38 + (i % 3) * 0.09
		c.esfera(Vector3(-8 + cos(a) * dist, 0.05, -8 + sin(a) * dist), r, anillo[i % 4], false, 0.15)

	# ---- bosque otoñal (13) + frondosos de contraste (3)
	c.arbol(Vector3(-16, 0, -12), "otoñal", 1.3)
	c.arbol(Vector3(-14, 0, 2), "otoñal", 1.1)
	c.arbol(Vector3(-18, 0, -4), "otoñal", 1.0)
	c.arbol(Vector3(-4, 0, -13), "otoñal", 1.2)
	c.arbol(Vector3(2, 0, -12), "otoñal", 1.05)
	c.arbol(Vector3(14, 0, -13), "otoñal", 1.25)
	c.arbol(Vector3(19, 0, -6), "otoñal", 1.0)
	c.arbol(Vector3(18, 0, 6), "otoñal", 1.15)
	c.arbol(Vector3(15, 0, 11), "otoñal", 1.0)
	c.arbol(Vector3(-12, 0, 9), "otoñal", 1.2)
	c.arbol(Vector3(-19, 0, 12), "otoñal", 1.05)
	c.arbol(Vector3(-2, 0, -6), "otoñal", 0.95)
	c.arbol(Vector3(4, 0, -14), "otoñal", 1.1)
	c.arbol(Vector3(-16, 0, 7), "frondoso", 1.1)
	c.arbol(Vector3(11, 0, -12), "frondoso", 1.0)
	c.arbol(Vector3(-6, 0, 4), "frondoso", 0.9)

	# ---- HUERTO DE CALABAZAS (8,2): parcela de tierra oscura sin colisión
	c.caja(Vector3(8, 0.05, 2), Vector3(7.0, 0.1, 5.0), c.mat("", Color(0.32, 0.24, 0.17)), false)
	var calabaza = c.mat("", Color(1.45, 0.75, 0.3))
	var tallo = c.mat("", Color(0.4, 0.5, 0.25))
	var calabazas := [
		[5.5, 2.5, 0.4], [7.0, 1.0, 0.3], [8.5, 3.5, 0.45], [10.0, 1.5, 0.34],
		[6.5, 4.0, 0.28], [9.5, 4.2, 0.38], [10.5, 3.0, 0.3]]
	for p in calabazas:
		var r: float = p[2]
		c.esfera(Vector3(p[0], r * 0.8, p[1]), r, calabaza, false, 0.8)
		c.cilindro(Vector3(p[0], r * 1.6 + 0.05, p[1]), 0.04, 0.14, tallo, false)

	# ---- ESPANTAPÁJAROS (8,-0.5) vigilando el huerto desde el norte
	var madera = c.mat("wood", Color(0.66, 0.5, 0.34))
	c.cilindro(Vector3(8, 0.9, -0.5), 0.07, 1.8, madera, true)
	c.caja(Vector3(8, 1.35, -0.5), Vector3(1.3, 0.09, 0.09), madera, false)
	c.caja(Vector3(8, 1.0, -0.5), Vector3(0.55, 0.8, 0.3), c.mat("", Color(0.7, 0.4, 0.35)), false)
	c.esfera(Vector3(8, 1.95, -0.5), 0.24, c.mat("", Color(1.1, 0.95, 0.75)), false)
	var sombrero = c.mat("", Color(0.3, 0.24, 0.16))
	c.cilindro(Vector3(8, 2.16, -0.5), 0.32, 0.06, sombrero, false)
	c.cilindro(Vector3(8, 2.27, -0.5), 0.18, 0.16, sombrero, false)

	# ---- valla de madera en 3 lados del huerto (norte abierto, junto al espantapájaros)
	c.valla(Vector3(4.2, 0, 2), PI / 2.0, 5.0)
	c.valla(Vector3(11.8, 0, 2), PI / 2.0, 5.0)
	c.valla(Vector3(8, 0, 4.8), 0.0, 7.6)

	# ---- pacas de heno: cilindros acostados
	var heno = c.mat("", Color(1.3, 1.0, 0.5))
	for p in [Vector3(-3, 0, -3), Vector3(-15, 0, 5), Vector3(16, 0, -11)]:
		var paca = c.cilindro(p + Vector3(0, 0.45, 0), 0.45, 0.9, heno, true)
		paca.rotation.z = deg_to_rad(90)

	# ---- montones de hojas repartidos por el bosque
	var montones := [
		[3.0, 6.0, 0.7, hoja1], [6.0, -11.0, 0.55, hoja2], [-11.0, -2.0, 0.8, hoja3],
		[-17.0, -9.0, 0.6, hoja2], [12.0, 8.0, 0.65, hoja1], [-3.0, 9.0, 0.5, hoja3]]
	for m in montones:
		c.esfera(Vector3(m[0], 0.05, m[1]), m[2], m[3], false, 0.15)

	# ---- hierba del sotobosque
	c.hierba(Vector3(0, 0, 0), 40, 12.0, false, 81)
