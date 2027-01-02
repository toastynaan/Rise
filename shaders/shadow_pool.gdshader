// A pool of living shadow on the floor: black in the middle, with a green
// rim that crawls. Used by FingerMark and Grave Step.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 color : source_color = vec3(0.07, 0.86, 0.55);
uniform float fade = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float turn = atan(p.y, p.x);
	float r = length(p) + 0.06 * sin(turn * 5.0 + TIME * 3.0) + 0.04 * sin(turn * 9.0 - TIME * 4.0);
	float swirl = paint_noise(vec2(turn * 2.0 + r * 5.0 - TIME * 1.5, r * 4.0));
	float rim = 1.1 - abs(r - 0.74) / 0.14;
	float heat = max(rim * 0.8, (swirl - 0.55) * 1.7 * step(r, 0.74)) - (1.0 - fade) * 0.9;
	vec4 light = paint(heat, vec3(0.003, 0.018, 0.012), color * 0.3, color * 0.8, color * 1.3);
	float dark = hard(0.0, 0.78 - r) * 0.9 * fade;
	vec4 done = light + vec4(vec3(0.003, 0.012, 0.009) * dark, dark) * (1.0 - light.a);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
