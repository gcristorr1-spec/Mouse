shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D albedo_texture : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float sway_amount = 0.035;
uniform vec2 viento_dir = vec2(1.0, 0.3);
global uniform float reloj_clima;
global uniform float viento;
global uniform float rafaga_x;
global uniform float rafaga;

void vertex() {
	vec3 origen = MODEL_MATRIX[3].xyz;
	float fase = reloj_clima * 1.7 + origen.x * 0.41 + origen.z * 0.23;
	float balanceo = sin(fase) + 0.5 * sin(fase * 2.3);
	float altura = clamp(VERTEX.y + 1.4, 0.0, 2.8);
	VERTEX.xz += normalize(viento_dir) * balanceo * altura * sway_amount * (0.35 + viento);
	// ráfaga viajera: una banda que cruza el mundo doblando el follaje
	float banda = exp(-pow((origen.x - rafaga_x) / 3.5, 2.0)) * rafaga;
	VERTEX.xz += normalize(viento_dir) * banda * altura * 0.24;
	VERTEX.y -= banda * altura * 0.05;
	// sombra de nubes que cruza el mundo (coordenadas de mundo)
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float nube = sin(wp.x * 0.16 + reloj_clima * 0.22) * sin(wp.z * 0.13 - reloj_clima * 0.17);
	COLOR = vec4(vec3(0.86 + 0.14 * smoothstep(-1.0, 1.0, nube)), 1.0);
}

void fragment() {
	vec4 c = texture(albedo_texture, UV) * tint;
	if (c.a < 0.5) {
		discard;
	}
	ALBEDO = c.rgb * COLOR.rgb;
	ROUGHNESS = 1.0;
}
