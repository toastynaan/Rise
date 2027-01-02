// Draws the summoned dead: the ordinary mannequin in other colours. See
// SummonLooks for the looks and ArmyRenderer for the script that fills in
// the numbers.
//
// Per vertex:   UV2.x = body part, see MannequinSpec.Part.
// Per summon:   COLOR rgb = tint. COLOR.a = 1 for the standing army, less
//               for the passing dead, which shine green.
//               INSTANCE_CUSTOM x = walk phase, y = swing amount,
//               z = hit flash, w = pose: 0 to 1 is a strike from start to
//               end, 1 to 2 is climbing out of the floor (2 = just begun).
shader_type spatial;

#include "res://shaders/paint.gdshaderinc"

uniform float arm_pivot_height = 1.45;
uniform float leg_pivot_height = 0.8;
uniform float swing_angle = 0.7;
// How much each arm swings with the walk, and joins in a strike.
uniform float left_swing = 1.0;
uniform float right_swing = 1.0;
uniform float left_strike = 0.0;
uniform float right_strike = 1.0;
// 1 for archers: a strike holds both arms out in front.
uniform float aims = 0.0;
// 0 is solid. Above 0 the body wavers and frays like smoke.
uniform float smoke = 0.0;
// Dark gaps painted on the chest.
uniform float ribs = 0.0;
uniform float eye_glow = 1.0;
uniform float core_glow = 0.0;
// How much of the body is soaked in blood that runs down it.
uniform float blood = 0.0;
uniform float rim = 0.12;
uniform vec3 glow_color : source_color = vec3(0.07, 0.86, 0.55);
uniform vec3 flash_color : source_color = vec3(1.0, 0.86, 0.72);

varying float ghost;
varying float flash;
varying float climbing;
varying float body_size;
varying vec3 rest;
varying flat int part_id;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float strike_angle(float t) {
	if (aims > 0.5) {
		return 1.5 * smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.8, 1.0, t));
	}
	// Back over the head, then down hard.
	float lift = smoothstep(0.0, 0.5, t) * 2.7;
	float fall = smoothstep(0.55, 0.72, t) * 2.1;
	return (lift - fall) * (1.0 - smoothstep(0.85, 1.0, t));
}

void vertex() {
	int part = int(UV2.x + 0.5);
	part_id = part;
	ghost = 1.0 - COLOR.a;
	flash = INSTANCE_CUSTOM.z;
	rest = VERTEX;
	body_size = clamp(length(MODEL_MATRIX[0].xyz), 1.0, 1.8);
	float pose = INSTANCE_CUSTOM.w;
	climbing = clamp(pose - 1.0, 0.0, 1.0);
	float strike = pose <= 1.0 ? strike_angle(pose) : 0.0;
	float swing = sin(INSTANCE_CUSTOM.x) * swing_angle * INSTANCE_CUSTOM.y;

	float angle = 0.0;
	float pivot = 0.0;
	if (part == 3 || part == 4) {
		pivot = arm_pivot_height;
		float side = part == 3 ? 1.0 : -1.0;
		angle = swing * side * (part == 3 ? left_swing : right_swing);
		angle += strike * (part == 3 ? max(left_strike, aims) : right_strike);
		// Clawing upward, hand over hand.
		angle = mix(angle, 2.75 + 0.35 * sin(climbing * 18.0 + side * 1.6), smoothstep(0.0, 0.25, climbing));
	}
	if (part == 5 || part == 6) {
		pivot = leg_pivot_height;
		angle = swing * (part == 5 ? -1.0 : 1.0);
	}
	float c = cos(angle);
	float s = sin(angle);
	vec3 p = VERTEX;
	p.y -= pivot;
	VERTEX = vec3(p.x, p.y * c - p.z * s + pivot, p.y * s + p.z * c);
	NORMAL = vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * s, NORMAL.y * s + NORMAL.z * c);
	if (smoke > 0.0) {
		float low = 1.0 - clamp(rest.y, 0.0, 1.0);
		VERTEX.x += sin(TIME * 5.0 + rest.y * 7.0) * 0.09 * low * smoke;
		VERTEX.z += cos(TIME * 4.0 + rest.y * 6.0) * 0.09 * low * smoke;
		// The legs run together into a tail.
		VERTEX.xz *= mix(1.0, 0.45, low * smoke);
	}
}

void fragment() {
	// A body right in front of the camera thins out, so a giant never
	// hides the fight.
	float near = smoothstep(1.4 * body_size, 3.6 * body_size, length(VERTEX));
	if (hash(vec3(floor(FRAGCOORD.xy), 0.0)) > near) {
		discard;
	}
	float cloud = paint_noise(vec2(atan(rest.x, rest.z) * 2.5, rest.y * 6.0 - TIME * 2.2));
	if (smoke > 0.0 && cloud > rest.y * 1.5 + 0.18 + (1.0 - smoke)) {
		discard;
	}
	// Two flat tones of bone, laid on with a broad brush.
	float brush = paint_noise(vec2(rest.x + rest.z, rest.y) * 9.0) * 0.6 + paint_noise(vec2(rest.x - rest.z, rest.y * 0.6) * 21.0) * 0.4;
	vec3 tint = COLOR.rgb * mix(0.78, 1.06, hard(0.48, brush));
	// Dirt from the grave, darkest at the feet.
	tint *= mix(0.62, 1.0, hard(0.34, rest.y + (brush - 0.5) * 0.5));
	float gap = 0.0;
	if (part_id <= 1) {
		float rib = abs(fract(rest.y * 9.0 + abs(rest.x) * 1.6) - 0.5) * 2.0;
		float spine = 1.0 - hard(0.04, abs(rest.x));
		gap = hard(0.52, rib) * (1.0 - spine) * ribs;
	}
	tint *= 1.0 - gap * 0.9;
	float wet = 0.0;
	if (blood > 0.0) {
		float run = 0.5 * sin(rest.x * 31.0 + sin(rest.y * 9.0)) + 0.35 * sin(rest.z * 27.0 + rest.y * 4.0);
		wet = hard(0.52, blood * (0.62 + run + 0.3 * brush));
		tint = mix(tint, vec3(0.2, 0.002, 0.008), wet * 0.95);
	}
	// Shadows are ink. Only their border has colour.
	float shade = max(ghost, smoothstep(0.2, 0.6, smoke));
	tint = mix(tint, tint * 0.05 + glow_color * 0.009, shade);

	float away = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = hard(0.52, away + (cloud - 0.5) * 0.25 * shade);
	float line = hard(0.8, away) * (1.0 - shade);
	ALBEDO = mix(tint * (1.0 - line * 0.75), flash_color, flash * 0.7);
	ROUGHNESS = mix(0.9, 0.38, wet);
	SPECULAR = 0.2;
	vec3 light = glow_color * edge * (1.0 - line) * (rim * 0.45 + ghost * 0.8 + climbing * 1.3);
	light += glow_color * hard(0.72, away) * shade * 0.7;
	if (part_id == 2) {
		float eyes = 1.0 - hard(0.036, length(vec2(abs(rest.x) - 0.06, (rest.y - 1.69) * 1.5)));
		light += mix(glow_color, vec3(1.0), 0.35) * eyes * step(rest.z, -0.05) * (eye_glow + ghost) * 1.6;
	}
	// The heart burns in three hard rings between the ribs.
	float near_heart = distance(rest * vec3(1.0, 0.8, 0.3), vec3(0.0, 1.016, 0.0)) + 0.012 * sin(TIME * 4.0) + (brush - 0.5) * 0.04;
	float core = (1.0 - hard(0.2, near_heart)) * 0.3 + (1.0 - hard(0.13, near_heart)) * 0.35 + (1.0 - hard(0.065, near_heart)) * 0.6;
	light += glow_color * core * core_glow * 1.5 * (part_id == 1 ? 1.0 : 0.0) * (0.3 + gap);
	EMISSION = light + flash_color * flash * 0.4;
}

// Flat light with a hard border, as on every body. See body.gdshaderinc.
void light() {
	float facing = dot(NORMAL, LIGHT);
	float reach = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		reach = smoothstep(0.4, 0.6, ATTENUATION);
	}
	DIFFUSE_LIGHT += LIGHT_COLOR * smoothstep(0.08, 0.13, facing) * reach / PI;
}
