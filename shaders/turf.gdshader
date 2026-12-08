// Grassodendach: Gras, Erde, ein paar trockene Halme.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/noise.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * 6.0 + wp.y * 4.0;
	float n = fbm(p);
	float blades = vnoise(p * 9.0);
	vec3 grass = mix(vec3(0.20, 0.30, 0.11), vec3(0.38, 0.42, 0.18), n);
	vec3 dry = vec3(0.50, 0.44, 0.25);
	vec3 earth = vec3(0.22, 0.16, 0.10);
	vec3 c = mix(grass, dry, 0.35 * smoothstep(0.7, 0.9, blades));
	c = mix(c, earth, 0.4 * smoothstep(0.6, 0.8, fbm(p * 0.5 + 7.0)));
	ALBEDO = c * COLOR.rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
