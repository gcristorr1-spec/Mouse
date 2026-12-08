extends RefCounted
## MUNDO 1 — ALDEA SERENA (hub central). Hora dorada con lluvia que amaina
## hacia la noche según se encienden las llamas. Plaza de las Puertas al fondo.

static func def() -> Dictionary:
	var puertas: Array = []
	var destinos := [
		[2, "Bosque Verde"], [3, "Playa Serena"], [4, "Nieve Alta"],
		[5, "Desierto Cálido"], [6, "Montaña Gris"], [7, "Lago de Niebla"],
		[8, "Bosque Otoñal"], [9, "Pradera Nocturna"], [10, "Acantilado del Alba"]]
	for i in range(destinos.size()):
		var wid: int = destinos[i][0]
		puertas.append({
			"tag": "m%02d" % wid, "pos": Vector3(-16.0 + i * 4.0, 0, -12.5),
			"ry": 0.0, "estilo": "arco", "destino": wid, "destino_tag": "hub",
			"letrero": destinos[i][1]})
	# Llegadas seguras (v1.1): la fórmula general (2,1 m hacia el centro)
	# deja a Ñiomo rozando la casa oeste (m04) y DENTRO de la casa azul
	# (m08) al volver a la aldea — un «se queda pegado» real, medido con
	# la sonda de llegadas. Esas dos puertas aterrizan en el hueco libre
	# junto a su casa; el resto usa la fórmula general.
	for p in puertas:
		if p["tag"] == "m04":
			p["llegada"] = Vector3(-9.9, 0, -11.0)
		elif p["tag"] == "m08":
			p["llegada"] = Vector3(9.9, 0, -11.0)
	return {
		"id": 1, "nombre": "Aldea Serena", "semilla": 101,
		"suelo_tex": "grass", "suelo_tint": Color(0.82, 0.96, 0.78), "suelo_rep": 14.0,
		"cielo_top": Color(0.36, 0.42, 0.62), "cielo_horizonte": Color(0.98, 0.66, 0.38),
		"sol_color": Color(1.0, 0.72, 0.45), "sol_energia": 1.0, "sol_rot": Vector3(-32, -35, 0),
		"niebla": Color(0.72, 0.62, 0.55), "niebla_ini": 22.0, "niebla_fin": 70.0,
		"ambiente_color": Color(0.55, 0.52, 0.55), "ambiente_e": 0.45,
		"clima": "lluvia",
		"spawn": Vector3(0, 0, 11.5),
		"farol": Vector3(3.4, 0, -3.4),
		"puertas": puertas,
	}

static func _camino(c, x: float, z0: float, z1: float, ancho := 2.6) -> void:
	var largo := absf(z1 - z0)
	var m = c.mat("cobble", Color(1.02, 1.0, 0.98))
	m.uv1_scale = Vector3(ancho / 2.2, largo / 2.2, 1)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(ancho, largo)
	pm.material = m
	mi.mesh = pm
	mi.position = Vector3(x, 0.02, (z0 + z1) / 2.0)
	c.add_child(mi)

static func construir(c) -> void:
	# ---- caminos de adoquín
	_camino(c, 0.0, 11.8, 3.9)          # entrada -> orilla sur del arroyo
	_camino(c, -3.0, 1.0, -4.2)         # orilla norte -> plaza (desviado al puente)
	_camino(c, -1.5, 0.9, 0.9, 3.0)     # ensanche junto al puente norte
	_camino(c, 0.0, -4.2, -10.6, 3.4)   # plaza -> plaza de puertas
	# rotonda de la plaza
	var pm := PlaneMesh.new()
	pm.size = Vector2(38, 4.6)
	var mm = c.mat("cobble", Color(0.98, 0.96, 0.94))
	mm.uv1_scale = Vector3(16, 2, 1)
	pm.material = mm
	var plaza := MeshInstance3D.new()
	plaza.mesh = pm
	plaza.position = Vector3(0, 0.02, -12.4)
	c.add_child(plaza)

	# ---- arroyo (z 1.4..3.4) con muros de orilla y puente en x=-3
	c.agua(Vector3(0, 0.04, 2.4), 44.0, 2.0, Color(0.35, 0.55, 0.7))
	var piedra = c.mat("stone_wall", Color(1.0, 0.98, 0.95))
	piedra.uv1_scale = Vector3(6, 1, 1)
	for lado in [1.15, 3.65]:
		# dos tramos por orilla, con hueco alineado con el puente (x -4.8..-1.2)
		c.caja(Vector3(-13.4, 0.26, lado), Vector3(17.2, 0.52, 0.5), piedra, true)
		c.caja(Vector3(11.4, 0.26, lado), Vector3(25.2, 0.52, 0.5), piedra, true)
	# puente en arco: dos rampas que se ENCUENTRAN en la cima (z=2.4,
	# y≈0.75) sin cruzarse (si se cruzan, el voladizo bloquea al jugador);
	# los extremos bajos quedan enterrados: la superficie emerge del suelo
	# sin escalón para que la cápsula pueda subir.
	var rampa_s = c.caja(Vector3(-3.0, 0.279, 3.7), Vector3(3.0, 0.18, 2.6), piedra, true)
	rampa_s.rotation.x = deg_to_rad(16)
	var rampa_n = c.caja(Vector3(-3.0, 0.279, 1.1), Vector3(3.0, 0.18, 2.6), piedra, true)
	rampa_n.rotation.x = deg_to_rad(-16)
	for sx in [-4.42, -1.58]:
		var bar = c.caja(Vector3(sx, 0.63, 1.1), Vector3(0.22, 0.5, 2.6), piedra, true)
		bar.rotation.x = deg_to_rad(-16)
		var bar2 = c.caja(Vector3(sx, 0.63, 3.7), Vector3(0.22, 0.5, 2.6), piedra, true)
		bar2.rotation.x = deg_to_rad(16)

	# ---- casas de la aldea
	c.casa(Vector3(-6.5, 0, -8.6), 0.0, Color(1.0, 0.98, 0.94), "roof_red")
	c.casa(Vector3(6.8, 0, -9.2), -0.1, Color(0.97, 0.95, 0.92), "roof_blue", true, 1)
	c.casa(Vector3(-14.5, 0, -7.6), 0.16, Color(0.94, 0.92, 0.9), "roof_dark")
	c.casa(Vector3(14.8, 0, -7.2), -0.2, Color(1.0, 0.99, 0.95), "roof_red", true, 2)

	# ---- muro bajo de piedra entre jardín y plaza (con huecos en los caminos)
	c.caja(Vector3(-9.5, 0.45, -4.6), Vector3(12.5, 0.9, 0.45), piedra, true)
	c.caja(Vector3(11.5, 0.45, -4.6), Vector3(15.5, 0.9, 0.45), piedra, true)
	c.caja(Vector3(19.8, 0.45, -4.6), Vector3(4.0, 0.9, 0.45), piedra, true)

	# ---- vegetación y detalles
	c.arbol(Vector3(-19, 0, -2), "frondoso", 1.25)
	c.arbol(Vector3(19.5, 0, -1), "frondoso", 1.1)
	c.arbol(Vector3(-19.5, 0, 6), "frondoso", 1.0)
	c.arbol(Vector3(18, 0, 8), "cerezo", 1.05)
	c.arbol(Vector3(10.5, 0, 5.5), "frondoso", 0.9)
	c.arbol(Vector3(-11, 0, 7.5), "frondoso", 0.95)
	for p in [Vector3(-4.6, 0, -5.6), Vector3(4.9, 0, -5.7), Vector3(-2.2, 0, -6.4),
			Vector3(12.6, 0, -4.9), Vector3(-17.5, 0, -4.9), Vector3(8.6, 0, 0.6),
			Vector3(-8.8, 0, 0.4), Vector3(16.5, 0, 4.4), Vector3(-16.8, 0, 4.8)]:
		c.esfera(p + Vector3(0, 0.42, 0), 0.62, c.mat("leaves", Color(0.9, 1.05, 0.85)), true, 0.75)
	c.valla(Vector3(16.8, 0, 12.8), 0.5, 5.0)
	c.valla(Vector3(-17.5, 0, 12.2), -0.4, 4.0)
	c.hierba(Vector3(0, 0, 6.5), 90, 15.0, false, 11)
	c.hierba(Vector3(-9, 0, -1), 40, 6.0, true, 12)
	c.hierba(Vector3(10, 0, -0.5), 40, 6.0, true, 13)
	c.cartel(Vector3(2.2, 0, 10.6), "Aldea Serena", 0.0)

	# ---- vía del tren (z = 13.9, cruza toda la aldea de este a oeste)
	var grava = c.mat("dirt", Color(0.62, 0.6, 0.62))
	c.caja(Vector3(0, 0.03, 13.9), Vector3(44, 0.06, 2.2), grava, false)
	var acero = c.mat("", Color(0.35, 0.36, 0.4))
	acero.metallic = 0.7
	acero.roughness = 0.35
	for dz in [-0.55, 0.55]:
		c.caja(Vector3(0, 0.1, 13.9 + dz), Vector3(44, 0.08, 0.12), acero, false)
	for i in range(21):
		c.caja(Vector3(-21 + i * 2.1, 0.05, 13.9), Vector3(1.1, 0.05, 1.7),
			c.mat("wood", Color(0.5, 0.4, 0.3)), false)
	# paso a nivel de tablones donde cruza el camino de entrada (x = 0)
	c.caja(Vector3(0, 0.09, 13.9), Vector3(3.0, 0.04, 1.8), c.mat("wood", Color(0.72, 0.58, 0.4)), false)
	# señales del cruce: dos cruces de San Andrés con luz
	for sx in [-2.4, 2.4]:
		c.cilindro(Vector3(sx, 1.1, 12.6), 0.05, 2.2, acero, true)
		var cruz1 = c.caja(Vector3(sx, 2.35, 12.6), Vector3(0.9, 0.16, 0.05), c.mat("", Color(0.9, 0.9, 0.92)), false)
		cruz1.rotation.z = deg_to_rad(35)
		var cruz2 = c.caja(Vector3(sx, 2.35, 12.6), Vector3(0.9, 0.16, 0.05), c.mat("", Color(0.9, 0.9, 0.92)), false)
		cruz2.rotation.z = deg_to_rad(-35)

	# ---- tendedero entre la casa azul y un poste (ropa al viento, grupo "ropa")
	c.cilindro(Vector3(11.6, 1.15, -6.2), 0.06, 2.3, c.mat("wood", Color(0.6, 0.48, 0.34)), true)
	var cuerda = c.caja(Vector3(9.2, 2.25, -7.6), Vector3(5.6, 0.03, 0.03), c.mat("", Color(0.9, 0.88, 0.85)), false)
	cuerda.rotation.y = deg_to_rad(-17)
	for i in range(3):
		var telas = ["cloth_white", "cloth_red", "cloth_blue"]
		var prenda = c.caja(Vector3(7.6 + i * 1.7, 1.68, -8.05 + i * 0.5), Vector3(1.05, 1.15, 0.04),
			c.mat(telas[i], Color.WHITE), false)
		prenda.rotation.y = deg_to_rad(-17)
		prenda.add_to_group("ropa")

	# ---- banderines de la plaza (grupo "ropa")
	for sx in [-2.6, 2.6]:
		c.cilindro(Vector3(sx, 1.5, -10.8), 0.06, 3.0, c.mat("wood", Color(0.55, 0.43, 0.3)), true)
		var band = c.caja(Vector3(sx, 2.45, -10.8), Vector3(0.55, 0.95, 0.04),
			c.mat("cloth_red" if sx < 0 else "cloth_blue", Color.WHITE), false)
		band.add_to_group("ropa")
