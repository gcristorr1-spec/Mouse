class_name Util
extends RefCounted

## Ayudantes para construir modelos low-poly con texturas pixel art (nearest).

static var _cache: Dictionary = {}

static func material(nombre: String, escala_uv: Vector3 = Vector3.ONE, emision: Color = Color(0, 0, 0, 0)) -> StandardMaterial3D:
	var clave := nombre + "|" + str(escala_uv) + "|" + str(emision)
	if _cache.has(clave):
		return _cache[clave]
	var m := StandardMaterial3D.new()
	var tex: Texture2D = load("res://texturas/" + nombre + ".png")
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_scale = escala_uv
	if emision.a > 0.0:
		m.emission_enabled = true
		m.emission = emision
		m.emission_energy_multiplier = 1.6
	_cache[clave] = m
	return m

static func material_color(c: Color, emision: Color = Color(0, 0, 0, 0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if emision.a > 0.0:
		m.emission_enabled = true
		m.emission = emision
		m.emission_energy_multiplier = 1.8
	return m

static func caja(tam: Vector3, mat: Material, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	return mi

static func cuerpo_estatico(tam: Vector3, mat: Material, pos: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	var mi := caja(tam, mat)
	sb.add_child(mi)
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tam
	cs.shape = forma
	sb.add_child(cs)
	return sb
