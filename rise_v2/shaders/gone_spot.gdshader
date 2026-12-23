// The spot on the floor where somebody who left the world will fall back.
// INSTANCE_CUSTOM: x = how near the fall is (0 to 1), y = seed.
// Used by GoneView.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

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
	float inside = smoothstep(0.03, -0.05, edge);
	float rim = smoothstep(0.13, 0.0, abs(edge));
	ALBEDO = mix(dark, rim_color, rim);
	ALPHA = clamp(inside * mix(0.35, 0.8, nearness) + rim * mix(0.35, 0.95, nearness * nearness), 0.0, 1.0);
}
