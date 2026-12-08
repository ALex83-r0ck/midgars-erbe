// Holzschindeln in versetzten Reihen, mit Moos und Verwitterung. UV: x quer, y entlang der Dachneigung.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/noise.gdshaderinc"
uniform vec2 tiles = vec2(36.0, 14.0);
uniform vec3 wood = vec3(0.36, 0.25, 0.17);
uniform vec3 moss = vec3(0.22, 0.28, 0.12);

void fragment() {
	vec2 p = UV * tiles;
	float row = floor(p.y);
	p.x += mod(row, 2.0) * 0.5;
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float id = hash21(cell);
	float edge = smoothstep(0.0, 0.08, f.x) * smoothstep(1.0, 0.92, f.x) * smoothstep(0.0, 0.25, f.y);
	vec3 c = wood * (0.7 + 0.5 * id) * mix(0.45, 1.0, edge);
	c *= 0.85 + 0.15 * vnoise(vec2(f.x * 30.0, cell.y + f.y * 3.0));
	float m = smoothstep(0.55, 0.75, fbm(UV * vec2(5.0, 3.0)) + 0.15 * (1.0 - UV.y));
	ALBEDO = mix(c, moss * (0.8 + 0.4 * id), m) * COLOR.rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	NORMAL_MAP = vec3(0.5 + (f.x - 0.5) * 0.15, 0.5 + 0.25 * (1.0 - f.y), 1.0);
}
