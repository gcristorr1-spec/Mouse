shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D tex : source_color, filter_nearest, repeat_enable;
global uniform float viento;
global uniform float rafaga_x;
global uniform float rafaga;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float fase = wp.x * 1.35 + wp.z * 1.1;
	float alt = smoothstep(-0.25, 0.25, VERTEX.y);
	float balanceo = sin(TIME * 2.3 + fase) * 0.5 + sin(TIME * 3.7 + fase * 1.7) * 0.3;
	VERTEX.x += balanceo * 0.085 * viento * alt;
	float banda_h = exp(-pow((wp.x - rafaga_x) / 3.5, 2.0)) * rafaga;
	VERTEX.x += banda_h * 0.4 * alt;
	VERTEX.z += cos(TIME * 1.9 + fase) * 0.04 * viento * alt;
}

void fragment() {
	vec4 c = texture(tex, UV);
	if (c.a < 0.45) {
		discard;
	}
	ALBEDO = c.rgb;
	ROUGHNESS = 1.0;
}
