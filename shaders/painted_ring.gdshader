// A wave that runs over the ground, on a flat square from -1 to 1. Every
// school draws its front in its own way: tongues of flame, crystals, a
// jagged arc, torn blood. Made with SchoolPaint.ring().
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 ink : source_color = vec3(0.23, 0.13, 0.02);
uniform vec3 deep : source_color = vec3(0.7, 0.45, 0.1);
uniform vec3 mid : source_color = vec3(0.95, 0.75, 0.28);
uniform vec3 core : source_color = vec3(1.0, 0.95, 0.78);
// The number of the school. See Schools.School.
uniform int style = 1;
// 0 when the wave starts, 1 when it has reached the edge.
uniform float progress = 0.0;
// Below 1 it is thinner, for waves that come often.
uniform float strength = 1.0;
// How far it runs, in meters. Keeps the strokes the same size on wide waves.
uniform float radius = 3.0;
// A fan toward -Z when this is less than a half turn.
uniform float half_angle = 3.3;
uniform float seed = 0.0;

void vertex() {
	// Over the grass, not in it.
	vec4 place = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	place.xyz *= 1.0 - 0.5 / max(length(place.xyz), 2.0);
	POSITION = PROJECTION_MATRIX * place;
}

// The front at the sharp end and a tail that cools behind it. 0 at both ends.
float sweep_front(float behind, float width) {
	float x = behind / width;
	return clamp(min(x * 5.0, 1.0 - x), 0.0, 1.0) * 1.3;
}

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	float reach = length(place);
	float turn = atan(place.x, -place.y);
	float lanes = floor(clamp(radius * 9.0, 14.0, 84.0));
	float lane = (turn / TAU + 0.5) * lanes;
	float cell = mod(floor(lane), lanes);
	float own = paint_hash(vec2(cell, seed));
	float inside = abs(fract(lane) - 0.5) * 2.0;
	float at = mix(0.1, 0.9, progress);
	float meter = 1.0 / radius;
	float width = clamp(0.3 + radius * 0.09, 0.35, 0.95) * meter * mix(0.55, 1.0, strength) * (1.0 - progress * 0.35);
	float heat = 0.0;

	if (style == 3) {
		// Tongues of flame that lean outward and lick back.
		float lick = paint_noise(vec2(turn * lanes * 0.16 + seed, progress * 5.0)) * 0.6 + paint_noise(vec2(turn * lanes * 0.42, reach * radius * 2.0 - progress * 9.0)) * 0.4;
		float front = at + (lick - 0.35) * 0.75 * meter;
		heat = sweep_front(front - reach, width * (1.1 + lick * 1.6));
	} else if (style == 4) {
		// Crystals of ice stand out of the front.
		float spike = (1.0 - inside) * (0.25 + 0.95 * own) * meter * 0.75;
		heat = sweep_front(at + spike - reach, width * 0.9 + spike);
		heat -= step(0.5, fract(lane)) * 0.2 * step(0.01, heat);
		heat = max(heat, (1.0 - abs(reach - at * 0.72) * radius / 0.07) * 0.6 * step(0.4, own));
	} else if (style == 5) {
		// An arc that jumps from corner to corner, with side branches.
		float corner = mix(own, paint_hash(vec2(mod(cell + 1.0, lanes), seed)), fract(lane)) - 0.5;
		float front = at + corner * 0.6 * meter;
		heat = (1.0 - abs(reach - front) * radius / (0.15 * strength + 0.05)) * 1.25;
		float branch = (1.0 - inside / 0.3) * step(0.6, own) * step(reach, front) * step(front - (0.5 + own) * meter, reach);
		heat = max(heat, branch * 0.8);
	} else if (style == 6) {
		// Hooks that curl in toward the middle.
		float hook = fract((turn / TAU + 0.5) * floor(lanes * 0.4) + reach * radius * 0.35);
		heat = sweep_front(at - reach, width * (0.7 + 2.4 * smoothstep(0.35, 0.0, abs(hook - 0.5))));
	} else if (style == 7) {
		// Smoke: a slow wave with wisps that trail round.
		float wave = sin(turn * 5.0 + progress * 4.0 + seed) * 0.16 * meter;
		float wisp = fract((turn / TAU + 0.5) * 7.0 - reach * radius * 0.22 + seed);
		heat = sweep_front(at + wave - reach, width * 0.8);
		float trail = (1.0 - abs(wisp - 0.5) * 9.0) * step(reach, at) * smoothstep(at - 1.6 * meter, at, reach);
		heat = max(heat, trail * 0.75);
	} else if (style == 8) {
		// Two thin fronts, and the floor cracks between them.
		heat = sweep_front(at - reach, width * 0.62);
		heat = max(heat, sweep_front(at * 0.76 - reach, width * 0.4) * 0.72);
		float crack = (1.0 - inside / 0.22) * step(0.72, own) * step(reach, at) * step(at * 0.55, reach);
		heat = max(heat, crack * 0.6);
	} else if (style == 9) {
		// Torn blood, with drops that fly ahead of it.
		float torn = (paint_noise(vec2(turn * lanes * 0.2, seed)) - 0.4) * 0.8 * meter;
		heat = sweep_front(at + torn - reach, width * (0.8 + own * 1.2)) * 0.86;
		vec2 drop = vec2((fract(lane) - 0.5) * TAU / lanes * reach, reach - at - (0.2 + 0.45 * own) * meter) * radius;
		heat = max(heat, (1.0 - length(drop) / (0.05 + 0.08 * own)) * step(0.45, own) * 0.8);
	} else if (style == 10) {
		// A clean band of light with marks cut into it like a dial.
		heat = sweep_front(at - reach, width * 0.9);
		float mark = step(inside, 0.3) * step(mod(cell, 3.0), 0.5) * step(at - width * 2.1, reach) * step(reach, at - width * 1.15);
		heat = max(heat, mark * 0.62);
	} else if (style == 2) {
		// Fingers of the grave.
		float finger = pow(1.0 - inside, 0.6) * (0.4 + own) * 0.55 * meter;
		heat = sweep_front(at + finger - reach, width + finger) * 0.95;
	} else if (style == 0) {
		// Steel: arcs with gaps between them.
		float part = fract((turn / TAU + 0.5) * 5.0 + seed);
		heat = sweep_front(at - reach, width * 0.7 * sin(part * PI) + 0.0001);
	} else {
		// A blow: a hard front that throws dust and chips behind and ahead.
		heat = sweep_front(at - reach, width * (1.5 + 0.7 * own));
		float tail = (1.0 - inside / (0.55 * smoothstep(at - (0.5 + 1.3 * own) * meter, at, reach))) * step(reach, at - width) * step(at - (0.5 + 1.3 * own) * meter, reach);
		heat = max(heat, tail * 0.6 * step(0.35, own));
		vec2 chip = vec2((fract(lane) - 0.5) * TAU / lanes * reach, reach - at - 0.35 * own * meter) * radius;
		heat = max(heat, (1.0 - (abs(chip.x) + abs(chip.y)) / 0.09) * step(0.7, own) * 0.7);
	}

	heat -= progress * progress * progress * (0.35 + 0.9 * paint_noise(place * radius * 2.4 + seed));
	// It is dust and light, not a solid band: the ground tears it into rags.
	vec2 ground = floor(place * radius * 20.0) / 20.0 + seed;
	float rags = paint_noise(ground * 2.1) * 0.55 + paint_noise(ground * 6.3 + 7.0) * 0.45;
	heat = min(heat, 0.78) - smoothstep(0.62, 0.30, rags) * (0.45 + 0.5 * progress);
	heat *= step(abs(turn), half_angle) * step(reach, 1.0);
	vec4 done = paint(heat, ink, deep, mid, core * 1.15);
	done *= 0.72;
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
