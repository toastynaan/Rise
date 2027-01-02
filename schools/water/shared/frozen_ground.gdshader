// Ground that ice has broken open: dark blue slabs with light in the cracks between them,
// and a rim of frost. Projected onto the ground. See frozen_ground.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"
#include "res://schools/water/shared/on_ground.gdshaderinc"

// Half its width and half its length, in meters.
instance uniform vec2 half_size = vec2(1.0, 2.0);
// How far it has run along its length, 0 to 1.
instance uniform float opened = 1.0;
instance uniform float gone = 0.0;
// 1 as it breaks open, 0 when the light in it is out.
instance uniform float glow = 1.0;
instance uniform float own = 0.0;

const float DEEP = 1.2;

// x: distance to the border between two slabs, y: a number of the slab.
vec2 slabs(vec2 p) {
	vec2 cell = floor(p);
	float nearest = 8.0;
	float second = 8.0;
	float luck = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 other = cell + vec2(float(x), float(y));
			float far = distance(p, other + vec2(paint_hash(other), paint_hash(other + 31.7)));
			if (far < nearest) {
				second = nearest;
				nearest = far;
				luck = paint_hash(other + 7.0);
			} else {
				second = min(second, far);
			}
		}
	}
	return vec2(second - nearest, luck);
}

void fragment() {
	vec3 world;
	vec3 spot = get_spot(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX, world);
	if (!is_on_ground(spot, world, DEEP)) {
		discard;
	}
	vec2 place = spot.xz;
	float radius = min(half_size.x, half_size.y);
	vec2 over = max(abs(place) - half_size + radius, vec2(0.0));
	float edge = radius - length(over);
	// It starts at +Z and runs toward -Z.
	float run = (place.y + half_size.y) - (1.0 - opened) * half_size.y * 2.0;
	// A round one opens from its middle.
	edge = min(edge, half_size.x == half_size.y ? opened * radius - length(place) : run);
	vec2 broken = place + (vec2(paint_noise(place * 2.0), paint_noise(place * 2.0 + 9.0)) - 0.5) * 0.35 + own * 17.0;
	vec2 big = slabs(broken * 1.25);
	vec2 small = slabs(broken * 3.1);
	float ragged = edge - big.y * radius * 0.42 - small.y * 0.14 - gone * radius * 1.3;
	float inside = hard(0.0, ragged);
	float crack = 1.0 - smoothstep(0.02, 0.07, big.x);
	float thin = 1.0 - smoothstep(0.02, 0.09, small.x);
	vec3 tone = mix(vec3(0.010, 0.022, 0.075), vec3(0.030, 0.080, 0.230), big.y);
	tone = mix(tone, vec3(0.110, 0.270, 0.560), hard(0.78, small.y) * 0.35);
	tone = mix(tone, vec3(0.004, 0.008, 0.030), thin * 0.6);
	float middle = smoothstep(0.0, radius * 0.9, edge);
	vec3 light = mix(vec3(0.03, 0.20, 0.70), vec3(0.62, 0.92, 1.0) * 1.3, glow);
	tone = mix(tone, light, crack * (0.35 + 0.65 * middle * glow));
	// Frost creeps over its rim.
	float frost = 1.0 - smoothstep(0.0, 0.20, ragged);
	tone = mix(tone, vec3(0.55, 0.85, 1.0), frost * hard(0.42, paint_noise(place * 7.0) + 0.25 * frost));
	float cover = inside * 0.93 * (1.0 - smoothstep(0.75, 1.0, gone));
	ALBEDO = tone * cover;
	ALPHA = cover;
	PREMUL_ALPHA_FACTOR = 1.0;
}
