class_name Puerta
extends Area3D
## Puerta lógica entre mundos (ver CONTRATO.md, sección «Puerta»).
## La VISUAL la pone el Constructor (puerta_visual) y el teletransporte con
## fundido lo hace el juego, que conecta `body_entered`. El nodo queda en el
## origen del mundo; la forma, la luz y las partículas se colocan en
## coordenadas del mundo desde p_def.pos.
##
## v1.1 — dos estados bien distintos (órdenes de Darrin):
## · CERRADA (misión sin cumplir): hoja SÓLIDA (colisionador en la hoja: no
##   se atraviesa ni se cuela uno detrás de la fila de puertas) y aspecto
##   plain, luz roja tenue.
## · ABIERTA (portal vivo): sin colisión, con un destello del mundo destino
##   en el vano (gradiente con SUS colores de cielo, shader animado),
##   arcos eléctricos en el marco (emisión que parpadea) y chispas.

var tag := ""
var destino := 0
var destino_tag := ""
var activa := true
## true si la puerta está abierta (portal vivo). Lo fija el juego según la
## cadena de misiones; las pruebas lo consultan.
var es_portal := false

var _luz: OmniLight3D
var _bloqueo_col: CollisionShape3D
var _portal_raiz: Node3D
var _destello: MeshInstance3D
var _destello_mat: ShaderMaterial
var _arcos: Array = []
var _mat_arco: StandardMaterial3D
var _chispas: GPUParticles3D
var _chispas_mat: ParticleProcessMaterial
## multiplicador de chispas (perfiles de calidad / red FPS, v1.2):
## el juego lo fija; refrescar_chispas() reaplica el amount resultante.
var mult_chispas := 1.0

func refrescar_chispas() -> void:
	if _chispas != null:
		_chispas.amount = maxi(1, int(round((26.0 if es_portal else 10.0) * mult_chispas)))
var _fase := 0.0

const PORTAL_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 col_top : source_color = vec4(0.3, 0.45, 0.7, 1.0);
uniform vec4 col_horizonte : source_color = vec4(1.0, 0.7, 0.45, 1.0);
uniform vec4 col_brillo : source_color = vec4(0.65, 0.9, 1.0, 1.0);
void fragment() {
	float h = UV.y;
	vec3 c = mix(col_horizonte.rgb, col_top.rgb, smoothstep(0.05, 0.95, h));
	// resplandor del horizonte: el «otro lado» brilla cerca del suelo
	c += col_horizonte.rgb * 0.35 * pow(1.0 - h, 3.0);
	// vetas de luz que suben despacio (energía del portal)
	float veta = sin((UV.x * 14.0) + sin(TIME * 0.7 + UV.y * 5.0) * 1.5 - TIME * 1.3);
	c += col_brillo.rgb * 0.13 * pow(max(veta, 0.0), 3.0);
	// remolino suave hacia el centro
	vec2 d = UV - vec2(0.5, 0.45);
	float r = length(d * vec2(1.0, 1.5));
	c += col_brillo.rgb * 0.16 * pow(max(0.0, 1.0 - r * 1.6), 2.0) * (0.75 + 0.25 * sin(TIME * 2.2 - r * 9.0));
	// bordes eléctricos del vano
	float borde = smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.90, UV.x)
		* smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.92, UV.y);
	c = mix(col_brillo.rgb * 1.4, c, borde);
	ALBEDO = c;
	ALPHA = 0.94;
}
"""

static func crear(p_def: Dictionary) -> Puerta:
	var p := Puerta.new()
	p.tag = String(p_def.get("tag", ""))
	p.destino = int(p_def.get("destino", 0))
	p.destino_tag = String(p_def.get("destino_tag", ""))
	var pos: Vector3 = p_def.get("pos", Vector3.ZERO)
	var ry := float(p_def.get("ry", 0.0))
	p.collision_layer = 4
	p.collision_mask = 2
	p.monitoring = true
	# Zona de detección: caja centrada sobre la posición de la puerta.
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(1.7, 2.3, 1.1)
	col.shape = forma
	col.position = pos + Vector3(0, 1.15, 0)
	p.add_child(col)
	# Hoja sólida mientras la puerta esté cerrada (v1.1): un cuerpo
	# estático fino en el vano, girado como la visual. El juego lo apaga
	# al abrirse el portal (set_portal).
	var bloqueo := StaticBody3D.new()
	bloqueo.collision_layer = 1
	bloqueo.collision_mask = 0
	bloqueo.position = pos
	bloqueo.rotation.y = ry
	var bcol := CollisionShape3D.new()
	var bforma := BoxShape3D.new()
	bforma.size = Vector3(1.5, 2.1, 0.18)
	bcol.shape = bforma
	bcol.position = Vector3(0, 1.05, 0)
	bloqueo.add_child(bcol)
	p.add_child(bloqueo)
	p._bloqueo_col = bcol
	# Brillo mágico tenue (el juego lo pulsa con pulso() en el mundo activo).
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.35, 0.2)
	luz.light_energy = 0.55
	luz.omni_range = 2.2
	luz.position = pos + Vector3(0, 2.2, 0)
	p.add_child(luz)
	p._luz = luz
	# ---- portal vivo (oculto hasta que la misión se cumple) ----
	var raiz := Node3D.new()
	raiz.position = pos
	raiz.rotation.y = ry
	raiz.visible = false
	p.add_child(raiz)
	p._portal_raiz = raiz
	# destello del mundo destino: caja fina con el shader de portal
	p._destello_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = PORTAL_SHADER
	p._destello_mat.shader = sh
	var destello := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(1.5, 2.05, 0.04)
	caja.material = p._destello_mat
	destello.mesh = caja
	destello.position = Vector3(0, 1.06, 0)
	destello.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(destello)
	p._destello = destello
	# arcos eléctricos del marco: dos postes y un dintel finos, emisivos
	p._mat_arco = StandardMaterial3D.new()
	p._mat_arco.albedo_color = Color(0.75, 0.93, 1.0)
	p._mat_arco.emission_enabled = true
	p._mat_arco.emission = Color(0.55, 0.85, 1.0)
	p._mat_arco.emission_energy_multiplier = 1.2
	for datos in [[Vector3(-0.82, 1.05, 0), Vector3(0.06, 2.1, 0.06)],
			[Vector3(0.82, 1.05, 0), Vector3(0.06, 2.1, 0.06)],
			[Vector3(0, 2.14, 0), Vector3(1.7, 0.06, 0.06)]]:
		var arco := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = datos[1]
		bm.material = p._mat_arco
		arco.mesh = bm
		arco.position = datos[0]
		arco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(arco)
		p._arcos.append(arco)
	# Destellos: 10 motas que suben despacio (modo cerrado). En modo
	# portal se vuelven chispas eléctricas rápidas (ver set_portal).
	var chispas := GPUParticles3D.new()
	chispas.amount = 10
	chispas.lifetime = 1.6
	chispas.local_coords = false
	chispas.position = pos + Vector3(0, 0.25, 0)
	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3(0, 1, 0)
	proc.spread = 18.0
	proc.gravity = Vector3.ZERO
	proc.initial_velocity_min = 0.22
	proc.initial_velocity_max = 0.42
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(0.6, 0.1, 0.3)
	chispas.process_material = proc
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.07)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.albedo_texture = _textura_punto()
	qm.albedo_color = Color(0.55, 0.9, 1.0, 0.85)
	qm.emission_enabled = true
	qm.emission = Color(0.45, 0.8, 1.0)
	qm.emission_energy_multiplier = 1.2
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = qm
	chispas.draw_pass_1 = quad
	p.add_child(chispas)
	p._chispas = chispas
	p._chispas_mat = proc
	p._fase = randf() * TAU
	return p

static func _textura_punto() -> Texture2D:
	# Punto blanco radial de 8×8 generado en código (sin archivos externos).
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	var centro := Vector2(3.5, 3.5)
	for y in range(8):
		for x in range(8):
			var d := Vector2(x, y).distance_to(centro) / 4.0
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)

## Colores del cielo del mundo destino: el destello del portal se tiñe
## con ellos (el juego lo llama cuando ya conoce todas las definiciones).
func set_destino_colores(cielo_top: Color, cielo_horizonte: Color) -> void:
	_destello_mat.set_shader_parameter("col_top", cielo_top)
	_destello_mat.set_shader_parameter("col_horizonte", cielo_horizonte)

## Abre o cierra la puerta (lo llama el juego al cambiar las misiones):
## abierta = portal vivo sin colisión; cerrada = hoja sólida y plain.
func set_portal(abierta: bool) -> void:
	es_portal = abierta
	_portal_raiz.visible = abierta
	if _bloqueo_col != null:
		_bloqueo_col.disabled = abierta
	if abierta:
		_luz.light_color = Color(0.45, 0.8, 1.0)
		_luz.omni_range = 3.4
		# chispas eléctricas: rápidas, anchas, que caen
		_chispas.amount = maxi(1, int(round(26.0 * mult_chispas)))
		_chispas.lifetime = 0.7
		_chispas_mat.spread = 55.0
		_chispas_mat.gravity = Vector3(0, -2.2, 0)
		_chispas_mat.initial_velocity_min = 0.8
		_chispas_mat.initial_velocity_max = 1.9
		_chispas_mat.emission_box_extents = Vector3(0.75, 1.0, 0.2)
	else:
		_luz.light_color = Color(1.0, 0.35, 0.2)
		_luz.light_energy = 0.55
		_luz.omni_range = 2.2
		_chispas.amount = maxi(1, int(round(10.0 * mult_chispas)))
		_chispas.lifetime = 1.6
		_chispas_mat.spread = 18.0
		_chispas_mat.gravity = Vector3.ZERO
		_chispas_mat.initial_velocity_min = 0.22
		_chispas_mat.initial_velocity_max = 0.42
		_chispas_mat.emission_box_extents = Vector3(0.6, 0.1, 0.3)
	_chispas.restart()

func pulso(t: float) -> void:
	if es_portal:
		# parpadeo eléctrico: base viva + picos aleatorios de arco
		var f := 0.85 + 0.3 * sin(t * 31.0 + _fase) + 0.18 * sin(t * 57.0 + _fase * 2.0)
		if randf() < 0.05:
			f += randf_range(0.9, 1.7)
		_luz.light_energy = clampf(f, 0.5, 2.6)
		_mat_arco.emission_energy_multiplier = clampf(f * 1.6, 0.7, 3.4)
	else:
		# Latido suave de la luz cerrada: energía entre 0.35 y 0.75.
		_luz.light_energy = 0.55 + 0.2 * sin(t * 2.2 + _fase)
