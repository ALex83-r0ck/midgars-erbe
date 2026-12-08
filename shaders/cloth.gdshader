// Wolle und Leinen: Webstruktur, Farbe aus der Vertexfarbe.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/noise.gdshaderinc"
void fragment() {
	vec2 p = UV * vec2(220.0, 220.0);
	float weave = 0.5 + 0.5 * sin(p.x) * sin(p.y);
	float blot = fbm(UV * 7.0);
	ALBEDO = COLOR.rgb * (0.82 + 0.1 * weave) * mix(0.8, 1.05, blot);
	ROUGHNESS = 0.96;
	SPECULAR = 0.15;
	SSS_STRENGTH = 0.0;
}
