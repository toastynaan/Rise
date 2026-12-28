// The spot on the floor where somebody who left the world will fall back.
// INSTANCE_CUSTOM: x = how near the fall is (0 to 1), y = seed.
// Used by GoneView.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 dark : source_color = vec3(0.02, 0.015, 0.06);
uniform vec3 rim_color : source_color = vec3(0.55, 0.82, 1.0);

varying flat float nearness;
varying flat float seed;

void vertex() {
	nearness = INSTANCE_CUSTOM.x;
	seed = INSTANCE_CUSTOM.y;
}

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	float reach = length(place);
	float angle = atan(place.y, place.x);
	float ragged = 0.05 * sin(angle * 5.0 + seed * 9.0) + 0.035 * sin(angle * 11.0 - seed * 5.0);
	float edge = reach - 0.8 - ragged;
	float heat = (1.15 - abs(edge) / 0.12) * mix(0.5, 1.0, nearness);
	vec4 done = paint(heat, dark, rim_color * 0.35, rim_color, vec3(1.0) * 1.15);
	float hole = hard(0.0, -edge) * mix(0.4, 0.85, nearness);
	done += vec4(dark * hole, hole) * (1.0 - done.a);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
