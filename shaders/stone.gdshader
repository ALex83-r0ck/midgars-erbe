shader_type spatial;
#include "res://shaders/noise.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = fbm(wp.xz * 14.0 + wp.y * 9.0);
	float lich = smoothstep(0.66, 0.74, fbm(wp.xy * 20.0 + 3.0));
	vec3 c = COLOR.rgb * (0.7 + 0.45 * n);
	c = mix(c, vec3(0.55, 0.55, 0.35), lich * 0.5);
	ALBEDO = c;
	ROUGHNESS = 0.92;
}
