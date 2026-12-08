// Segel aus Wollstoff mit roten und hellen Bahnen. UV.x quer zum Segel.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/noise.gdshaderinc"
uniform vec3 stripe_a = vec3(0.55, 0.10, 0.08);
uniform vec3 stripe_b = vec3(0.80, 0.72, 0.58);
uniform float stripes = 7.0;
void fragment() {
	float s = step(0.5, fract(UV.x * stripes * 0.5));
	vec3 c = mix(stripe_b, stripe_a, s);
	float seam = smoothstep(0.0, 0.02, abs(fract(UV.x * stripes) - 0.5) - 0.47);
	float weave = 0.5 + 0.5 * sin(UV.x * 600.0) * sin(UV.y * 600.0);
	c *= (0.85 + 0.1 * weave) * mix(0.8, 1.0, fbm(UV * 5.0)) * (1.0 - 0.2 * seam);
	ALBEDO = c;
	ROUGHNESS = 0.95;
	BACKLIGHT = c * 0.35;
}
