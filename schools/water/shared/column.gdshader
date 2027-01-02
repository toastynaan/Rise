// A geyser: a twisted stem of water that shoots up, turns over at its top and falls to
// all sides. See water_column.gd. Made for a grid: UV.x goes around, UV.y up the stem
// and out over its head.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled, fog_disabled;

#include "res://schools/water/shared/water.gdshaderinc"
#include "res://schools/water/shared/water_clear.gdshaderinc"

// Radius, height, and a number of its own.
instance uniform vec3 shape = vec3(1.0, 3.0, 0.0);
// 0 on the ground, 1 at its full height.
instance uniform float risen = 1.0;
// 0 as it stands, 1 when it has fallen.
instance uniform float fallen = 0.0;

const float HEAD = 0.62;
const float TWIST = 3.4;
const float SPIN = 5.0;

varying vec2 meters;
varying float turn;
varying float head;

vec3 get_place(float angle, float t) {
	float stem = min(t / HEAD, 1.0);
	float over = clamp((t - HEAD) / (1.0 - HEAD), 0.0, 1.0);
	float winding = angle + stem * TWIST - TIME * SPIN;
	// Thick strands wind around each other.
	float strands = 1.0 + 0.13 * sin(winding * 3.0) + 0.07 * sin(winding * 5.0 + 1.0);
	float opened = smoothstep(0.45, 1.0, risen);
	float wide = shape.x * (0.44 + 0.62 * exp(-stem * 7.0) + 0.34 * pow(stem, 5.0)) * strands * mix(0.75, 1.0, risen) * (1.0 - 0.45 * fallen * (1.0 - over));
	vec2 ring = vec2(cos(angle), sin(angle));
	float lobe = 0.45 + 0.95 * paint_noise(ring * 2.2 + shape.z * 30.0 + TIME * 0.7);
	float out_by = wide + shape.x * (0.45 + 0.45 * lobe) * sin(over * PI * 0.5) * opened * (1.0 + 0.35 * fallen);
	float high = shape.y * risen * (stem + 0.24 * sin(over * PI * 0.75) * (0.5 + 0.7 * lobe) - 0.72 * pow(over, 2.3) * (0.55 + 0.6 * lobe) * (1.0 + 1.2 * fallen)) - shape.y * 0.55 * fallen * fallen * stem;
	return vec3(cos(angle) * out_by, max(high, 0.0) + 0.02, sin(angle) * out_by);
}

void vertex() {
	turn = UV.x * TAU;
	head = clamp((UV.y - HEAD) / (1.0 - HEAD), 0.0, 1.0);
	vec3 place = get_place(turn, UV.y);
	vec3 along = get_place(turn + 0.05, UV.y) - get_place(turn - 0.05, UV.y);
	vec3 upward = get_place(turn, UV.y + 0.015) - get_place(turn, UV.y - 0.015);
	NORMAL = normalize(cross(upward, along) + vec3(0.0, 0.0001, 0.0));
	meters = vec2(min(UV.y / HEAD, 1.0) * shape.y + head * shape.x * 1.4, 0.0);
	VERTEX = place;
	POSITION = water_position((MODEL_MATRIX * vec4(place, 1.0)).xyz, VIEW_MATRIX, PROJECTION_MATRIX);
}

void fragment() {
	vec3 normal = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	vec2 ring = vec2(cos(turn), sin(turn));
	// The strokes wind up around it as its strands do. A whole number fits, so that there
	// is no seam.
	float winding = turn + min(UV.y / HEAD, 1.0) * TWIST - TIME * SPIN;
	float around = abs(mod(winding, TAU) - PI) * 0.85;
	float strand = paint_noise(vec2(around * 4.0, meters.x * 0.7 - TIME * 4.0));
	float lobe = paint_noise(ring * 3.2 + shape.z * 12.0);
	// Its head tears from outside in, its stem from the ground up.
	float edge = (1.0 - head) * shape.x * 1.3 - (0.45 * lobe + fallen * (0.9 + 1.2 * lobe)) * shape.x;
	edge = min(edge, (UV.y + 0.05 - fallen * (0.9 + 0.4 * strand)) * shape.y + step(fallen, 0.001));
	edge = min(edge, (1.15 - fallen * 0.9 - strand * (0.30 + 0.35 * head + 0.4 * fallen)) * 0.8);
	// Its head falls apart into tongues.
	float tongue = 0.5 + 0.5 * sin(turn * 7.0 + lobe * 5.0 + shape.z * 40.0);
	float shred = paint_noise(vec2(around * 9.0, meters.x * 2.6 - TIME * 5.0));
	edge = min(edge, (0.60 + 0.35 * tongue + 0.55 * shred - head * 1.12) * shape.x * 0.8 + step(head, 0.001));
	vec3 foamed = water_foamed(edge, 0.15 + 0.10 * head, vec2(around * shape.x + lobe, meters.x * 0.8) + ring * 0.6);
	if (foamed.x < 0.0) {
		discard;
	}
	float light = water_lit(normal, INV_VIEW_MATRIX) * mix(0.80, 0.60, head) + UV.y * 0.12 - head * 0.16;
	vec3 tone = water_skin(vec2(meters.x - TIME * 6.0, around * mix(0.9, 1.5, head)), light, shape.z, 0.0);
	float rim = pow(1.0 - clamp(dot(normal, VIEW), 0.0, 1.0), 3.0);
	tone = mix(tone, water_pale(0.0), rim * 0.25);
	tone = water_clear(tone, normal, SCREEN_UV, 0.34, 0.0);
	tone += water_foam(0.0) * hard(0.5, water_gloss(normal, VIEW, VIEW_MATRIX)) * 0.8;
	// Foam is carried up the stem in streaks, and its foot boils.
	float line = smoothstep(0.60, 0.86, paint_noise(water_texel(vec2(around * 5.0, meters.x * 1.3 - TIME * 5.0)))) * 0.6 * (1.0 - smoothstep(0.0, 0.3, head));
	vec3 footed = water_foamed(UV.y * shape.y + 0.06, 0.10, vec2(around * shape.x, meters.x - TIME * 2.0));
	foamed.y = max(max(foamed.y * 0.6, footed.y * 0.75), line) * smoothstep(0.30, 0.62, paint_noise(water_texel(vec2(around * shape.x, meters.x - TIME * 3.0)) * 13.0));
	ALBEDO = water_add_foam(tone, foamed, max(water_lit(normal, INV_VIEW_MATRIX), 0.56), 0.0);
}
