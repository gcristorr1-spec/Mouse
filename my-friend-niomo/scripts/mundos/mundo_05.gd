extends RefCounted
## MUNDO 5 — DESIERTO CÁLIDO. Arena dorada bajo un sol duro: cactus, árboles
## secos blanqueados y una MESA de roca roja como hito. Al oeste, un pequeño
## oasis con palmeras guarda el farol. Choza de adobe al este del camino.

static func def() -> Dictionary:
	return {
		"id": 5, "nombre": "Desierto Cálido", "semilla": 505,
		"suelo_tex": "dirt", "suelo_tint": Color(1.3, 1.05, 0.65), "suelo_rep": 13.0,
		"cielo_top": Color(0.4, 0.55, 0.85), "cielo_horizonte": Color(0.98, 0.8, 0.55),
		"sol_color": Color(1.05, 0.85, 0.6), "sol_energia": 1.25, "sol_rot": Vector3(-52, -30, 0),
		"niebla": Color(0.85, 0.72, 0.52), "niebla_ini": 24.0, "niebla_fin": 75.0,
		"ambiente_color": Color(0.62, 0.55, 0.45), "ambiente_e": 0.55,
		"clima": "ninguno",
		"spawn": Vector3(0, 0, 12),
		"farol": Vector3(-11, 0, -8),
		"puertas": [
			{"tag": "hub", "pos": Vector3(4, 0, 13.8), "ry": 0.0, "estilo": "arco",
			 "destino": 1, "destino_tag": "m05", "letrero": "Aldea Serena"},
		],
	}

static func construir(c) -> void:
	# ---- LA MESA (hito): tres capas de roca roja que se estrechan + roca cima
	var mesa_mat = c.mat("stone_wall", Color(1.15, 0.7, 0.5))
	c.caja(Vector3(11, 0.6, -9), Vector3(7.0, 1.2, 5.0), mesa_mat, true)
	c.caja(Vector3(11, 1.75, -9), Vector3(5.4, 1.1, 3.8), mesa_mat, true)
	c.caja(Vector3(11, 2.8, -9), Vector3(3.6, 1.0, 2.6), mesa_mat, true)
	c.roca(Vector3(11, 3.3, -9), 1.2, Color(1.15, 0.7, 0.5))
	c.sombra_suave(Vector3(11, 0, -9), 4.2)

	# ---- OASIS (oeste): agua turquesa, 3 palmeras y un anillo de hierba fresca
	# (el farol de def() queda en su orilla sur, a -11,-8)
	c.agua(Vector3(-11, 0.04, -6), 6.5, 5.0, Color(0.35, 0.6, 0.65))
	c.arbol(Vector3(-14.6, 0, -3.9), "palma", 1.1)
	c.arbol(Vector3(-7.5, 0, -4.1), "palma", 0.95)
	c.arbol(Vector3(-13.9, 0, -9.4), "palma", 1.0)
	c.hierba(Vector3(-11, 0, -6), 30, 3.4, false, 51)
	c.sombra_suave(Vector3(-11, 0, -6), 3.6)

	# ---- choza de adobe (refugio del desierto)
	c.casa(Vector3(6, 0, 2), -0.3, Color(1.15, 0.95, 0.75), "roof_dark")

	# ---- cactus dispersos (lejos de spawn, farol, puerta, oasis y la mesa)
	c.cactus(Vector3(-18, 0, -12), 1.2)
	c.cactus(Vector3(-5, 0, -13), 0.9)
	c.cactus(Vector3(18.5, 0, -2), 1.3)
	c.cactus(Vector3(-19, 0, 4), 1.0)
	c.cactus(Vector3(16, 0, 9), 0.8)
	c.cactus(Vector3(-6, 0, 5), 1.1)
	c.cactus(Vector3(2, 0, -6), 0.95)
	c.cactus(Vector3(-16, 0, 12), 1.15)
	c.cactus(Vector3(19, 0, -13), 0.85)

	# ---- árboles secos blanqueados por el sol
	c.arbol(Vector3(-18, 0, -6), "seco", 1.1)
	c.arbol(Vector3(4, 0, -12), "seco", 0.9)
	c.arbol(Vector3(18, 0, 5), "seco", 1.2)
	c.arbol(Vector3(-14, 0, -13.5), "seco", 1.0)

	# ---- rocas cálidas dispersas
	c.roca(Vector3(-19.5, 0, -14.5), 0.8, Color(1.1, 0.75, 0.55))
	c.roca(Vector3(0, 0, -14.5), 1.0, Color(1.05, 0.72, 0.52))
	c.roca(Vector3(19.5, 0, 12), 0.9, Color(1.12, 0.78, 0.58))
	c.roca(Vector3(-8, 0, -0.5), 0.7, Color(1.08, 0.74, 0.54))
	c.roca(Vector3(14, 0, -14), 0.85, Color(1.1, 0.7, 0.5))
	c.roca(Vector3(-20, 0, 9), 1.1, Color(1.06, 0.73, 0.53))

	# ---- troncos blanqueados (madera muerta tirada en la arena)
	var hueso = c.mat("wood", Color(1.28, 1.22, 1.05))
	var t1 = c.cilindro(Vector3(-3.5, 0.18, -9.5), 0.18, 2.4, hueso, true)
	t1.rotation.z = deg_to_rad(90)
	var t2 = c.cilindro(Vector3(15.5, 0.15, 13.5), 0.15, 1.9, hueso, true)
	t2.rotation.x = deg_to_rad(90)
	var t3 = c.cilindro(Vector3(-17.5, 0.16, 7.5), 0.16, 2.1, hueso, true)
	t3.rotation.z = deg_to_rad(90)
	t3.rotation.y = deg_to_rad(35)

	# ---- dunas bajas en los bordes. v1.2: CON colisión (elipsoide que
	# hereda el aplastado visual): sin ella Ñiomo se hundía en la arena y
	# empujaba contra el muro invisible del borde = «se pega, se bugea».
	var arena = c.mat("dirt", Color(1.28, 1.03, 0.63))
	c.esfera(Vector3(-20, 0, -14), 7.0, arena, true, 0.18)
	c.esfera(Vector3(20, 0, 14.5), 6.0, arena, true, 0.18)
	c.esfera(Vector3(-20.5, 0, 13), 5.0, arena, true, 0.18)
	c.esfera(Vector3(20.5, 0, -15), 5.5, arena, true, 0.18)
	c.esfera(Vector3(-1, 0, -15.5), 5.0, arena, true, 0.18)
	c.esfera(Vector3(-21, 0, -1), 4.5, arena, true, 0.18)
