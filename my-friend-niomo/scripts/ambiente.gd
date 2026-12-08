class_name Ambiente
extends Node

## Sistema de entorno / iluminación / clima de «Aldea Serena».
## El juego crea el WorldEnvironment con crear_entorno() y, al cambiar de
## mundo o de progreso (llamas encendidas), llama a aplicar() con la def()
## del mundo activo. El clima se instancia con crear_clima() y su densidad
## se regula con set_clima_intensidad().

var cielo_mat: ProceduralSkyMaterial

# Colores de la versión "profunda" (atardecer → noche).
const NAVY := Color(0.03, 0.06, 0.16)
const NAVY_NIEBLA := Color(0.05, 0.08, 0.16)
const CREPUSCULO := Color(0.45, 0.28, 0.30) # naranja-azulado de anochecer
const LUNA := Color(0.55, 0.65, 0.9)


func crear_entorno() -> WorldEnvironment:
	var we := WorldEnvironment.new()
	var env := Environment.new()

	cielo_mat = ProceduralSkyMaterial.new()
	cielo_mat.energy_multiplier = 1.0
	var cielo := Sky.new()
	cielo.sky_material = cielo_mat
	env.background_mode = Environment.BG_SKY
	env.sky = cielo
	env.ambient_light_source = Environment.AMBIENT_SOURCE_BG

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.06

	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 1.1
	env.glow_bloom = 0.08
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_sun_scatter = 0.25
	# fog_light_color / fog_depth_begin / fog_depth_end los fija aplicar().

	we.environment = env
	return we


## Interpola el mood de `def` hacia su versión profunda según `progreso`
## (0..1). El juego pasa progreso = llamas/10 en la aldea y progreso*0.35
## en el resto de mundos; aquí la interpolación es honesta, sin casos.
func aplicar(we: WorldEnvironment, sol: DirectionalLight3D, def: Dictionary, progreso: float) -> void:
	if we == null or we.environment == null:
		return
	var env := we.environment
	var p := clampf(progreso, 0.0, 1.0)

	var top: Color = def.get("cielo_top", Color(0.35, 0.55, 0.85))
	var horizonte: Color = def.get("cielo_horizonte", Color(0.75, 0.85, 0.95))
	var sol_color: Color = def.get("sol_color", Color(1.0, 0.95, 0.85))
	var sol_energia: float = def.get("sol_energia", 1.0)
	var sol_rot: Vector3 = def.get("sol_rot", Vector3(-38, -30, 0))
	var niebla: Color = def.get("niebla", Color(0.7, 0.8, 0.7, 1))
	var niebla_ini: float = def.get("niebla_ini", 18.0)
	var niebla_fin: float = def.get("niebla_fin", 60.0)
	var ambiente_color: Color = def.get("ambiente_color", Color(0.7, 0.8, 0.9))
	var ambiente_e: float = def.get("ambiente_e", 0.5)

	# Versiones profundas.
	var top_prof := Color(top.r * 0.35, top.g * 0.35, top.b * 0.35).lerp(NAVY, 0.45)
	var hor_prof := Color(horizonte.r * 0.55, horizonte.g * 0.55, horizonte.b * 0.55).lerp(CREPUSCULO, 0.4)
	var sol_color_prof := sol_color.lerp(LUNA, 0.75)
	var sol_energia_prof := sol_energia * 0.25
	var niebla_prof := niebla.lerp(NAVY_NIEBLA, 0.7)

	var top_act := top.lerp(top_prof, p)
	var hor_act := horizonte.lerp(hor_prof, p)

	# Cielo.
	var mat := cielo_mat
	if mat == null and env.sky != null:
		mat = env.sky.sky_material as ProceduralSkyMaterial
	if mat != null:
		mat.sky_top_color = top_act
		mat.sky_horizon_color = hor_act
		mat.ground_bottom_color = Color(top_act.r * 0.5, top_act.g * 0.5, top_act.b * 0.5, top_act.a)
		mat.ground_horizon_color = hor_act

	# Sol (la rotación no se interpola salvo una bajada leve de altura).
	if sol != null:
		sol.light_color = sol_color.lerp(sol_color_prof, p)
		sol.light_energy = lerpf(sol_energia, sol_energia_prof, p)
		var rot := sol_rot
		rot.x = lerpf(rot.x, -18.0, p * 0.5)
		sol.rotation_degrees = rot

	# Niebla.
	env.fog_light_color = niebla.lerp(niebla_prof, p)
	env.fog_depth_begin = niebla_ini
	env.fog_depth_end = niebla_fin * (1.0 - 0.2 * p)

	# Ambiente (con fuente SKY, color/energía actúan como multiplicadores).
	env.ambient_light_color = ambiente_color.lerp(Color(0.35, 0.42, 0.6), p * 0.6)
	env.ambient_light_energy = ambiente_e * (1.0 - 0.3 * p)


# ---------------------------------------------------------------- clima ---

func _textura_punto() -> ImageTexture:
	# Punto blanco suave 16×16 generado en código (nieve / luciérnagas).
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := Vector2(x - 7.5, y - 7.5).length() / 7.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)


func _quad_particula(tex: Texture2D, tam: Vector2, mat: Material) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = tam
	if mat != null:
		q.material = mat
	return q


func _mat_billboard(tex: Texture2D, tint := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tex
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _nuevo_sistema(cantidad: int, vida: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "P"
	p.amount = cantidad
	p.lifetime = vida
	p.explosiveness = 0.0
	p.local_coords = false
	# AABB amplia: con local_coords=false las partículas se reparten por el
	# mundo y el AABB por defecto las haría desaparecer por frustum culling.
	p.visibility_aabb = AABB(Vector3(-32, -6, -26), Vector3(64, 26, 52))
	return p


## Devuelve un Node3D con el GPUParticles3D como hijo llamado "P".
func crear_clima(tipo: String) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Clima_" + tipo

	match tipo:
		"lluvia":
			var p := _nuevo_sistema(800, 0.75)
			var pm := ParticleProcessMaterial.new()
			pm.direction = Vector3(0.18, -1, 0)
			pm.spread = 3.0
			pm.gravity = Vector3(0, -4, 0)
			pm.initial_velocity_min = 14.0
			pm.initial_velocity_max = 17.0
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pm.emission_box_extents = Vector3(26, 8, 20)
			p.process_material = pm
			p.position.y = 8.0
			var tex := load("res://textures/rain.png") as Texture2D
			p.draw_pass_1 = _quad_particula(tex, Vector2(0.06, 0.5), _mat_billboard(tex))
			raiz.add_child(p)
			# Salpicaduras en el suelo (segundo emisor, hijo "S")
			var s := _nuevo_sistema(240, 0.38)
			s.name = "S"
			var sm := ParticleProcessMaterial.new()
			sm.direction = Vector3(0, 1, 0)
			sm.spread = 180.0
			sm.gravity = Vector3.ZERO
			sm.initial_velocity_min = 0.0
			sm.initial_velocity_max = 0.05
			sm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			sm.emission_box_extents = Vector3(24, 0.2, 18)
			s.process_material = sm
			s.position.y = 0.15
			var ftex := load("res://textures/foam.png") as Texture2D
			var fm := _mat_billboard(ftex)
			fm.albedo_color = Color(1, 1, 1, 0.5)
			s.draw_pass_1 = _quad_particula(ftex, Vector2(0.16, 0.16), fm)
			raiz.add_child(s)
		"nieve":
			var p := _nuevo_sistema(420, 6.0)
			var pm := ParticleProcessMaterial.new()
			pm.direction = Vector3(0, -1, 0)
			pm.spread = 180.0
			pm.gravity = Vector3(0, -0.6, 0)
			pm.initial_velocity_min = 0.4
			pm.initial_velocity_max = 0.8
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pm.emission_box_extents = Vector3(26, 9, 20)
			p.process_material = pm
			p.position.y = 8.0
			var tex := _textura_punto()
			p.draw_pass_1 = _quad_particula(tex, Vector2(0.09, 0.09), _mat_billboard(tex))
			raiz.add_child(p)
		"hojas":
			var p := _nuevo_sistema(130, 5.0)
			var pm := ParticleProcessMaterial.new()
			pm.direction = Vector3(0.3, -1, 0.1)
			pm.spread = 35.0
			pm.gravity = Vector3(0, -0.5, 0)
			pm.initial_velocity_min = 0.7
			pm.initial_velocity_max = 1.3
			pm.color = Color(1.2, 0.6, 0.25)
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pm.emission_box_extents = Vector3(26, 8, 20)
			p.process_material = pm
			p.position.y = 7.0
			var tex := load("res://textures/tuft.png") as Texture2D
			p.draw_pass_1 = _quad_particula(tex, Vector2(0.16, 0.16), _mat_billboard(tex))
			raiz.add_child(p)
		"luciernagas":
			var p := _nuevo_sistema(60, 7.0)
			var pm := ParticleProcessMaterial.new()
			pm.direction = Vector3(0, 1, 0)
			pm.spread = 180.0
			pm.gravity = Vector3.ZERO
			pm.initial_velocity_min = 0.15
			pm.initial_velocity_max = 0.35
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pm.emission_box_extents = Vector3(22, 2.5, 16)
			p.process_material = pm
			p.position.y = 1.2
			var tex := _textura_punto()
			var m := _mat_billboard(tex, Color(0.8, 1.0, 0.45))
			m.emission_enabled = true
			m.emission = Color(0.8, 1.0, 0.45)
			m.emission_energy_multiplier = 2.0
			p.draw_pass_1 = _quad_particula(tex, Vector2(0.07, 0.07), m)
			raiz.add_child(p)
		_: # "ninguno" u otro: nodo vacío
			pass
	return raiz


func set_clima_intensidad(nodo: Node3D, f: float) -> void:
	if nodo == null:
		return
	var p := nodo.get_node_or_null("P") as GPUParticles3D
	if p != null:
		p.amount_ratio = clampf(f, 0.0, 1.0)
	var s := nodo.get_node_or_null("S") as GPUParticles3D
	if s != null:
		s.amount_ratio = clampf(f, 0.0, 1.0)
	# Las luciérnagas además se apagan del todo con intensidad ~0.
	if nodo.name == "Clima_luciernagas":
		nodo.visible = f > 0.02
