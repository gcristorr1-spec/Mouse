extends RefCounted
## MUNDO 9 — PRADERA NOCTURNA. Noche azul profunda a la luz de la luna:
## luciérnagas por toda la pradera de flores y un círculo de menhires al
## fondo, con el farol brillando en su centro como un faro.

static func def() -> Dictionary:
	return {
		"id": 9, "nombre": "Pradera Nocturna", "semilla": 909,
		"suelo_tex": "grass", "suelo_tint": Color(0.7, 0.88, 0.76), "suelo_rep": 14.0,
		"cielo_top": Color(0.03, 0.05, 0.14), "cielo_horizonte": Color(0.14, 0.2, 0.35),
		"sol_color": Color(0.6, 0.7, 1.0), "sol_energia": 0.85, "sol_rot": Vector3(-55, -40, 0),
		"niebla": Color(0.18, 0.22, 0.36), "niebla_ini": 16.0, "niebla_fin": 55.0,
		"ambiente_color": Color(0.42, 0.5, 0.68), "ambiente_e": 1.2,
		"clima": "luciernagas",
		"spawn": Vector3(0, 0, 12.5),
		"farol": Vector3(0, 0, -6),
		"puertas": [
			{"tag": "hub", "pos": Vector3(6, 0, 13.8), "ry": 0.0, "estilo": "arco",
				"destino": 1, "destino_tag": "m09", "letrero": "Aldea Serena"},
		],
	}

static func construir(c) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 909

	# ---- círculo de menhires en (0,0,-6), radio 3.6
	# 9 huecos cada 40°; el de 0° (sur, +Z) queda LIBRE como entrada,
	# alineado con el camino que viene del spawn (0,0,12.5) hacia -Z.
	var centro := Vector3(0, 0, -6)
	var piedra_menhir = c.mat("stone_wall", Color(0.7, 0.75, 0.9))
	for i in range(1, 9):
		var ang := deg_to_rad(i * 40.0)
		var altura := rng.randf_range(1.8, 2.6)
		var p := centro + Vector3(sin(ang) * 3.6, altura / 2.0 - 0.08, cos(ang) * 3.6)
		var menhir = c.caja(p, Vector3(0.7, altura, 0.5), piedra_menhir, true, -ang)
		# inclinaciones leves y únicas, como piedras antiguas asentadas
		menhir.rotation.x = rng.randf_range(-0.05, 0.05)
		menhir.rotation.z = rng.randf_range(-0.06, 0.06)
	# disco plano de piedra en el centro, bajo el farol (sin colisión)
	c.cilindro(centro + Vector3(0, 0.06, 0), 1.2, 0.12,
		c.mat("stone_wall", Color(0.75, 0.8, 0.95)), false)
	# piedritas sueltas marcando el sendero de entrada al círculo
	for j in range(3):
		c.roca(Vector3(-1.3, 0, -1.2 + j * -1.6), 0.45, Color(0.68, 0.73, 0.88))
		c.roca(Vector3(1.3, 0, -1.2 + j * -1.6), 0.4, Color(0.68, 0.73, 0.88))

	# ---- pradera de flores (hierba con flores, sin colisión)
	c.hierba(Vector3(0, 0, 0), 60, 10.0, true, 91)
	c.hierba(Vector3(10, 0, 4), 50, 7.0, true, 92)

	# ---- estanque al oeste: agua quieta que refleja la luna + anillo de rocas
	c.agua(Vector3(-11, 0.04, 5), 7.0, 5.0, Color(0.2, 0.3, 0.5))
	for k in range(9):
		var a := TAU * k / 9.0 + 0.2
		c.roca(Vector3(-11 + cos(a) * 3.7, 0, 5 + sin(a) * 2.7),
			rng.randf_range(0.5, 0.85), Color(0.6, 0.66, 0.8))

	# ---- árboles en los bordes (siluetas oscuras contra el cielo nocturno)
	c.arbol(Vector3(-19, 0, -12), "cerezo", 1.2)
	c.arbol(Vector3(19, 0, -11), "cerezo", 1.1)
	c.arbol(Vector3(-18.5, 0, 11), "cerezo", 1.0)
	c.arbol(Vector3(20, 0, 7), "frondoso", 1.15)
	c.arbol(Vector3(11, 0, -13.5), "frondoso", 1.05)

	# ---- tronco caído junto al frondoso del norte, con setas que brillan
	var tronco = c.cilindro(Vector3(9.2, 0.28, -11.2), 0.28, 2.6,
		c.mat("wood", Color(0.55, 0.42, 0.3)), true)
	tronco.rotation.z = deg_to_rad(90)
	tronco.rotation.y = deg_to_rad(18)
	var seta_mat = c.mat("", Color(0.5, 1.0, 0.7), Color(0.4, 1.0, 0.6), 1.6)
	for s in [Vector3(8.2, 0.1, -10.4), Vector3(8.7, 0.09, -10.1),
			Vector3(10.1, 0.1, -11.9), Vector3(10.5, 0.08, -11.5)]:
		var seta = c.esfera(s, 0.11, seta_mat, false, 0.7)
		seta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# ---- rocas dispersas bañadas de luna (lejos de spawn, puerta y farol)
	c.roca(Vector3(-16, 0, -4), 0.9, Color(0.65, 0.7, 0.85))
	c.roca(Vector3(16.5, 0, -3), 0.7, Color(0.65, 0.7, 0.85))
	c.roca(Vector3(-6, 0, 9), 0.6, Color(0.65, 0.7, 0.85))
	c.cartel(Vector3(1.8, 0, 10.8), "Pradera Nocturna", 0.0)
