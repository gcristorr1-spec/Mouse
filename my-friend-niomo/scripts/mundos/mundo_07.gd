extends RefCounted
## MUNDO 7 — LAGO DE NIEBLA. Un gran lago quieto llena el centro bajo una
## niebla blanca espesa. El agua NO se puede pisar: bancos bajos de piedra
## con colisión cercan todo el lago y la única entrada es el muelle de
## madera del sur, al final del cual arde el farol. En una islita al
## noroeste se alza un árbol solitario como hito del paisaje.

static func def() -> Dictionary:
	return {
		"id": 7, "nombre": "Lago de Niebla", "semilla": 707,
		"suelo_tex": "grass", "suelo_tint": Color(0.6, 0.8, 0.72), "suelo_rep": 13.0,
		"cielo_top": Color(0.55, 0.62, 0.68), "cielo_horizonte": Color(0.8, 0.85, 0.85),
		"sol_color": Color(0.9, 0.92, 0.9), "sol_energia": 0.7, "sol_rot": Vector3(-30, -45, 0),
		"niebla": Color(0.78, 0.83, 0.85), "niebla_ini": 7.0, "niebla_fin": 30.0,
		"ambiente_color": Color(0.55, 0.62, 0.65), "ambiente_e": 0.55,
		"clima": "ninguno",
		"spawn": Vector3(0, 0, 13.5),
		"farol": Vector3(0, 0, 3.2),
		"puertas": [
			{"tag": "hub", "pos": Vector3(-8, 0, 14), "ry": 0.0, "estilo": "tronco",
			 "destino": 1, "destino_tag": "m07", "letrero": "Aldea Serena"},
			{"tag": "playa", "pos": Vector3(12, 0, 13), "ry": -0.5, "estilo": "tronco",
			 "destino": 3, "destino_tag": "lago", "letrero": "Playa Serena"},
		],
	}

static func construir(c) -> void:
	var piedra = c.mat("stone_wall", Color(0.92, 0.95, 0.94))
	var madera = c.mat("wood", Color(0.78, 0.6, 0.4))
	var madera_osc = c.mat("wood", Color(0.6, 0.45, 0.3))

	# ---- el lago (x -17..17, z -12..8): plano de agua SIN colisión…
	c.agua(Vector3(0, 0.03, -2), 34.0, 20.0, Color(0.5, 0.66, 0.7))

	# ---- …pero cercado por bancos bajos de piedra CON colisión (h 0.4).
	# Orilla norte (completa) y orillas este/oeste (completas):
	c.caja(Vector3(0, 0.2, -12), Vector3(35.0, 0.4, 0.5), piedra, true)
	c.caja(Vector3(-17, 0.2, -2), Vector3(0.5, 0.4, 20.5), piedra, true)
	c.caja(Vector3(17, 0.2, -2), Vector3(0.5, 0.4, 20.5), piedra, true)
	# Orilla sur en DOS tramos: hueco central x -1.1..1.1 (z=8) = el muelle.
	c.caja(Vector3(-9.05, 0.2, 8), Vector3(15.9, 0.4, 0.5), piedra, true)
	c.caja(Vector3(9.05, 0.2, 8), Vector3(15.9, 0.4, 0.5), piedra, true)

	# ---- sendero de tierra: spawn -> rampa del muelle (libre de props)
	var mp = c.mat("dirt", Color(0.9, 0.85, 0.75))
	mp.uv1_scale = Vector3(1.2, 3.0, 1)
	var senda := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(2.4, 5.6)
	plano.material = mp
	senda.mesh = plano
	senda.position = Vector3(0, 0.02, 11.2)
	c.add_child(senda)

	# ---- muelle de madera (único paso sobre el agua)
	# Rampa en la orilla sur: del suelo (y=0) a la cubierta (tope y≈0.42).
	var rampa = c.caja(Vector3(0, 0.16, 8.45), Vector3(2.2, 0.12, 1.3), madera, true)
	rampa.rotation.x = deg_to_rad(16)
	# Cubierta principal: de z=8 a z=3.4.
	c.caja(Vector3(0, 0.35, 5.7), Vector3(2.2, 0.14, 4.6), madera, true)
	# Plataforma final más ancha bajo el farol (0,0,3.2).
	c.caja(Vector3(0, 0.35, 3.2), Vector3(2.8, 0.14, 0.8), madera, true)
	# Postes laterales que se hunden en el agua (decorativos, sin colisión
	# y lejos del farol para no estorbar su zona de proximidad).
	for pz in [7.4, 5.9]:
		for px in [-1.15, 1.15]:
			c.cilindro(Vector3(px, 0.05, pz), 0.09, 0.9, madera_osc, false)

	# ---- islita al noroeste: montículo de tierra + árbol solitario
	c.esfera(Vector3(-8, 0.15, -6), 2.3, c.mat("dirt", Color(0.85, 0.75, 0.6)), false, 0.35)
	c.arbol(Vector3(-8, 0.55, -6), "frondoso", 1.5)
	c.roca(Vector3(-9.7, 0.3, -4.9), 0.8)
	c.roca(Vector3(-6.5, 0.3, -7.2), 0.6)
	c.sombra_suave(Vector3(-8, 0.06, -6), 2.4)

	# ---- bote de remos varado en la orilla norte (3 cajas de madera)
	var bote_ry := 0.5
	c.caja(Vector3(9, 0.25, -11.5), Vector3(2.4, 0.12, 1.1), madera, true, bote_ry)
	var lado1 = c.caja(Vector3(9.26, 0.4, -11.06), Vector3(2.4, 0.35, 0.1), madera_osc, true, bote_ry)
	lado1.rotation.x = deg_to_rad(-20)
	var lado2 = c.caja(Vector3(8.74, 0.4, -11.94), Vector3(2.4, 0.35, 0.1), madera_osc, true, bote_ry)
	lado2.rotation.x = deg_to_rad(20)

	# ---- juncos en las orillas (3 manchas; lejos del eje spawn->muelle)
	c.hierba(Vector3(-11, 0, 9.0), 28, 3.5, false, 71)
	c.hierba(Vector3(11, 0, 9.0), 28, 3.5, false, 72)
	c.hierba(Vector3(-3, 0, -12.7), 28, 3.5, false, 73)
	# hierba rala en las franjas de tierra
	c.hierba(Vector3(-19, 0, 10), 20, 2.5, false, 74)
	c.hierba(Vector3(19, 0, 10), 20, 2.5, false, 75)

	# ---- 5 frondosos en tierra firme (orilla norte y laterales)
	c.arbol(Vector3(-14, 0, -14.2), "frondoso", 1.15)
	c.arbol(Vector3(13.5, 0, -14.2), "frondoso", 1.0)
	c.arbol(Vector3(-19.6, 0, 1.0), "frondoso", 1.2)
	c.arbol(Vector3(19.6, 0, -3.0), "frondoso", 1.05)
	c.arbol(Vector3(-16, 0, 11.5), "frondoso", 0.95)
	# rocas sueltas en las franjas laterales
	c.roca(Vector3(19.8, 0, 6.5), 0.9)
	c.roca(Vector3(-20, 0, -10), 0.7)

	c.cartel(Vector3(2.6, 0, 12.4), "Lago de Niebla", 0.0)
