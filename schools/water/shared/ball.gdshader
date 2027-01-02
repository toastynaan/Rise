// A ball of water: clear and lit from above, with the stream winding around it and a cap
// of foam. Made for a SphereMesh of radius 1. See water_ball.gd.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled;

#include "res://schools/water/shared/water.gdshaderinc"
#include "res://schools/water/shared/water_clear.gdshaderinc"

instance uniform float seed = 0.0;
// How much its skin moves.
uniform float wobble : hint_range(0.0, 0.5) = 0.10;

varying vec3 skin;

void vertex() {
	skin = VERTEX;
	float bump = sin(VERTEX.x * 3.1 + TIME * 8.0 + seed * 9.0) + sin(VERTEX.y * 3.7 - TIME * 7.0) + sin(VERTEX.z * 3.4 + TIME * 6.0);
	VERTEX *= 1.0 + bump * 0.33 * wobble;
}

void fragment() {
	vec3 normal = normalize(NORMAL);
	float facing = clamp(dot(normal, VIEW), 0.0, 1.0);
	float angle = atan(skin.z, skin.x);
	// The stream winds up around it. Mirrored, so there is no seam.
	float winding = mod(angle + skin.y * 1.8 - TIME * 3.0, TAU);
	float around = abs(winding - PI);
	float light = water_lit(normal, INV_VIEW_MATRIX);
	vec3 tone = water_skin(vec2(around * 0.9, skin.y * 0.85), light, seed, 0.0);
	tone = water_clear(tone, normal, SCREEN_UV, 0.22 * facing, 0.0);
	tone = mix(tone, water_pale(0.0), hard(0.44, 1.0 - facing) * 0.9);
	// The cap of foam, and a thin bright rim.
	vec3 foamed = water_foamed(0.93 - light + 0.10 * paint_noise(vec2(around * 1.5, TIME)), 0.07, vec2(around, skin.y * 1.2));
	tone = water_add_foam(tone, vec3(0.0, foamed.y, foamed.z), light, 0.0);
	tone = mix(tone, water_foam(0.0) * WATER_SHINE, hard(0.74, 1.0 - facing));
	tone += water_foam(0.0) * hard(0.5, water_gloss(normal, VIEW, VIEW_MATRIX));
	ALBEDO = tone;
}
