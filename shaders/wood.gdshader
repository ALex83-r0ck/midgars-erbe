// Holz: Maserung entlang der UV-Länge (v), Farbton je Brett über die Vertexfarbe.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/noise.gdshaderinc"
uniform float grain_scale = 60.0;

void fragment() {
	vec2 uv = UV;
	float ring = fbm(vec2(uv.x * 6.0, uv.y * grain_scale * 0.08));
	float grain = sin((uv.x * 40.0 + ring * 6.0) * 3.1416);
	float streak = vnoise(vec2(uv.x * 90.0, uv.y * 3.0));
	float k = 0.78 + 0.12 * grain + 0.15 * streak;
	float dirt = fbm(uv * vec2(3.0, 8.0));
	ALBEDO = COLOR.rgb * k * mix(0.75, 1.0, dirt);
	ROUGHNESS = 0.82 + 0.1 * streak;
	SPECULAR = 0.25;
}
