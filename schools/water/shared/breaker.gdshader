// A breaking wave: a long smooth back, a crest that turns over, a hollow front, and a
// thin film of water behind it. Straight for Water Wave, closed to a ring for Water
// Pulse, or a part of a ring for Water Splash. See water_breaker.gd. Made for a grid: UV.x goes along the crest, UV.y from the
// end of the film over the crest to the foot in front. It rolls toward -Z, or outward.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled, fog_disabled;

#include "res://schools/water/shared/water.gdshaderinc"
#include "res://schools/water/shared/water_clear.gdshaderinc"

// Half its width in meters, its height, how far its sides hang back, a number of its own.
instance uniform vec4 shape = vec4(1.2, 1.3, 0.4, 0.0);
// Above 0 it is a ring of this radius.
instance uniform float radius = 0.0;
// Half of the angle that a part of a ring covers. Above 3.1 it is a whole one.
instance uniform float sector = 3.15;
// 0 before it has risen, 1 at its full height.
instance uniform float risen = 1.0;
// 0 as it rolls, 1 when it has broken and run out.
instance uniform float broken = 0.0;
instance uniform float dark = 0.0;

// It gets lower between these distances to the camera, in meters.
const float LOW_WITHIN = 3.5;
const float FULL_FROM = 7.5;
const float FILM = 0.20;
const float CREST = 0.70;
const float LIP = 0.80;

varying vec2 meters;
varying float tall;
varying float side;

vec2 curve(vec2 a, vec2 b, vec2 c, vec2 d, float t) {
	float s = 1.0 - t;
	return a * s * s * s + b * 3.0 * s * s * t + c * 3.0 * s * t * t + d * t * t * t;
}

// The cross section, in heights: how far ahead, and how high.
vec2 get_profile(float t) {
	if (t < FILM) {
		return vec2(mix(-2.7, -1.55, t / FILM), 0.03);
	}
	if (t < CREST) {
		return curve(vec2(-1.55, 0.03), vec2(-0.62, 0.05), vec2(-0.38, 0.86), vec2(0.06, 1.0), (t - FILM) / (CREST - FILM));
	}
	if (t < LIP) {
		return curve(vec2(0.06, 1.0), vec2(0.30, 1.08), vec2(0.58, 1.00), vec2(0.64, 0.70), (t - CREST) / (LIP - CREST));
	}
	return curve(vec2(0.64, 0.70), vec2(0.30, 0.74), vec2(0.02, 0.28), vec2(0.34, 0.0), (t - LIP) / (1.0 - LIP));
}

// How high the crest stands at a place along it, as a share of the height.
float get_crest(float along) {
	float moving = TIME * 0.9;
	if (radius > 0.0) {
		float turn = along * min(sector, PI);
		vec2 ring = vec2(cos(turn), sin(turn));
		float ups = 0.66 + 0.46 * paint_noise(ring * 2.3 + shape.w * 30.0 + moving) + 0.22 * (paint_noise(ring * 6.0 - moving) - 0.5);
		return sector > 3.1 ? ups : ups * pow(max(1.0 - along * along, 0.0), 0.5);
	}
	float peaks = 0.70 + 0.40 * paint_noise(vec2(along * shape.x * 1.5 + shape.w * 30.0, moving)) + 0.22 * (paint_noise(vec2(along * shape.x * 4.0, moving * 1.4)) - 0.5);
	return peaks * pow(max(1.0 - along * along, 0.0), 0.62);
}

vec3 get_place(float along, float t) {
	float crest = get_crest(along);
	vec2 cut = get_profile(t);
	float high = shape.y * crest * risen * pow(max(1.0 - broken, 0.0), 1.3);
	float ahead = cut.x * shape.y * mix(0.55, 1.0, crest) * mix(0.6, 1.0, risen) + broken * shape.y * (t > FILM ? 0.7 : 0.3);
	float up = cut.y * high + 0.02;
	if (radius > 0.0) {
		float out_by = max(radius + ahead, 0.02);
		float turn = along * min(sector, PI);
		return vec3(sin(turn) * out_by, up, -cos(turn) * out_by);
	}
	return vec3(along * shape.x, up, -ahead + along * along * shape.z * shape.x);
}

void vertex() {
	side = UV.x * 2.0 - 1.0;
	vec3 place = get_place(side, UV.y);
	vec3 across = get_place(side + 0.02, UV.y) - get_place(side - 0.02, UV.y);
	vec3 onward = get_place(side, UV.y + 0.02) - get_place(side, UV.y - 0.02);
	NORMAL = normalize(cross(across, onward) + vec3(0.0, 0.0001, 0.0));
	tall = shape.y * get_crest(side);
	meters = vec2(UV.y * 4.2 * shape.y, side * shape.x);
	if (radius > 0.0) {
		// Mirrored on a whole ring, or its two ends would not meet.
		meters.y = (sector > 3.1 ? abs(side) * PI : side * sector) * max(radius, 0.5);
	}
	// Right before the camera it lies low, or it would hide the fight.
	vec3 stands = (MODEL_MATRIX * vec4(place, 1.0)).xyz;
	place.y *= mix(0.3, 1.0, smoothstep(LOW_WITHIN, FULL_FROM, distance(stands, CAMERA_POSITION_WORLD)));
	VERTEX = place;
	POSITION = water_position((MODEL_MATRIX * vec4(place, 1.0)).xyz, VIEW_MATRIX, PROJECTION_MATRIX);
}

void fragment() {
	vec3 normal = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	float film = 1.0 - smoothstep(FILM - 0.02, FILM + 0.14, UV.y);
	// Two that cross, or it would tear into squares.
	float strand = 0.55 * paint_noise(vec2(meters.y * 2.4 + shape.w * 20.0, meters.x * 0.8 + TIME * 1.5)) + 0.45 * paint_noise(vec2(meters.y * 3.1 + meters.x * 1.7, meters.x * 1.5 - meters.y * 1.2 + TIME * 1.5));
	float edge = UV.y * 3.0 * shape.y - 0.5 * strand * film;
	if (sector < 3.1) {
		// A splash leaves the ground behind it dry.
		edge = (UV.y - 0.16) * 3.0 * shape.y - 0.6 * strand * film;
	}
	if (radius <= 0.0 || sector < 3.1) {
		float wide = radius > 0.0 ? sector * max(radius, 0.5) : shape.x;
		edge = min(edge, (1.0 - abs(side)) * wide * 1.3 - 0.25 * strand * film);
	}
	edge = min(edge, (1.10 - broken * 1.15 - strand * (0.25 + broken * 0.5)) * 0.8);
	// A low wave has thin foam.
	float fine = clamp(shape.y / 1.7, 0.36, 0.95);
	vec3 foamed = water_foamed(edge, (0.13 + 0.05 * broken) * fine, meters.yx * vec2(1.0, 0.8) + vec2(0.0, TIME * 0.9));
	// The thin film behind it has no border, it only makes the ground wet.
	foamed.yz *= 1.0 - film;
	if (foamed.x < 0.0) {
		discard;
	}
	float light = water_lit(normal, INV_VIEW_MATRIX) * 0.72 + smoothstep(FILM, CREST, UV.y) * 0.30;
	light *= UV.y > LIP ? 0.62 : 1.0;
	// The stream climbs the back and runs over the crest.
	vec3 tone = water_skin(vec2(meters.x - TIME * 2.6, meters.y), light, shape.w, dark);
	float rim = pow(1.0 - clamp(dot(normal, VIEW), 0.0, 1.0), 3.0);
	tone = mix(tone, water_pale(dark), rim * 0.45 * (1.0 - film));
	tone = water_clear(tone, normal * (1.0 - film), SCREEN_UV, mix(0.24, 0.86, film), dark);
	tone += water_foam(dark) * water_gloss(normal, VIEW, VIEW_MATRIX) * 0.7 * (1.0 - film);
	// Foam lies on the crest, runs down its back in tongues, and lines the foot in front.
	float tongue = pow(paint_noise(vec2(meters.y * 2.6 + shape.w * 11.0, 4.0)), 2.0) * 0.55;
	float from_crest = UV.y < CREST + 0.03 ? (CREST + 0.03 - UV.y) * 2.3 * shape.y - tongue * tall : max(UV.y - LIP + 0.02, 0.0) * 2.6 * shape.y;
	vec3 capped = water_foamed(from_crest + 0.02, 0.16 * fine, vec2(meters.y, meters.x * 0.7 - TIME * 1.1));
	vec3 footed = water_foamed((1.0 - UV.y) * 2.4 * shape.y, 0.12 * fine, vec2(meters.y, meters.x - TIME * 0.5));
	foamed.yz = max(foamed.yz, max(capped.yz, footed.yz));
	ALBEDO = water_add_foam(tone, foamed, water_lit(normal, INV_VIEW_MATRIX), dark);
}
