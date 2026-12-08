shader_type canvas_item;

// Tilt-shift por bandas con mipmaps + grado de color por mundo.
// Receta adaptada de jeff-studio-scene (MIT) — ver INVESTIGACION-GITHUB-HD2D.md §3:
// el DOF de cámara NO existe en gl_compatibility; el desenfoque sale del nivel
// de mip según la banda vertical: primer plano muy borroso, fondo algo borroso,
// banda central nítida. El grado (tinte/contraste/saturación) lo fija juego.gd
// al cambiar de mundo desde el def() de cada mundo.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;

uniform float zone_blur = 1.0;
uniform float pixel_size = 0.0; // 0 = desactivado; 2.0 = rejilla pixel-art 2x
uniform vec3 region_tint : source_color = vec3(1.0);
uniform float grado_contraste = 1.06;
uniform float grado_saturacion = 1.10;
uniform float grado_gamma = 1.0;
uniform float vignette : hint_range(0.0, 1.0) = 0.32;

void fragment() {
	vec2 uv = UV;
	if (pixel_size > 0.5) {
		vec2 rejilla = vec2(1280.0, 720.0) / pixel_size;
		uv = (floor(uv * rejilla) + 0.5) / rejilla;
	}
	float cerca = smoothstep(0.79, 1.0, uv.y) * 2.7;
	float lejos = (1.0 - smoothstep(0.27, 0.48, uv.y)) * 1.25;
	float lod = max(cerca, lejos) * zone_blur;
	vec3 c = textureLod(screen_texture, uv, lod).rgb;

	c = pow(c, vec3(grado_gamma));
	c = (c - 0.5) * grado_contraste + 0.5;
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(lum), c, grado_saturacion);
	c *= region_tint;

	float vig = smoothstep(0.55, 1.05, distance(UV, vec2(0.5, 0.46)));
	c *= 1.0 - vignette * vig;

	COLOR = vec4(c, 1.0);
}
