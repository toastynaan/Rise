// Draws the summoned dead: the ordinary mannequin in other colours. See
// SummonLooks for the looks and ArmyRenderer for the script that fills in
// the numbers.
//
// Per vertex:   UV2.x = body part, see MannequinSpec.Part.
// Per summon:   COLOR rgb = tint. COLOR.a = 1 for the standing army, less
//               for the passing dead, which shine violet.
//               INSTANCE_CUSTOM x = walk phase, y = swing amount,
//               z = hit flash, w = pose: 0 to 1 is a strike from start to
//               end, 1 to 2 is climbing out of the floor (2 = just begun).
shader_type spatial;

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
uniform vec3 glow_color : source_color = vec3(0.66, 0.32, 1.0);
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
	}
}

void fragment() {
	// A body right in front of the camera thins out, so a giant never
	// hides the fight.
	float near = smoothstep(1.4 * body_size, 3.6 * body_size, length(VERTEX));
	if (hash(vec3(floor(FRAGCOORD.xy), 0.0)) > near) {
		discard;
	}
	if (smoke > 0.0) {
		float fray = clamp(rest.y * 1.3 + (1.0 - smoke), 0.0, 1.0);
		if (hash(floor(rest * 22.0) + floor(TIME * 9.0)) > fray + 0.25) {
			discard;
		}
	}
	vec3 tint = COLOR.rgb * (0.78 + 0.3 * hash(floor(rest * 26.0)));
	// Dirt from the grave, darkest at the feet.
	tint *= 0.7 + 0.3 * smoothstep(0.0, 1.1, rest.y);
	float gap = 0.0;
	if (part_id <= 1) {
		float rib = abs(fract(rest.y * 9.0 + abs(rest.x) * 1.6) - 0.5) * 2.0;
		float spine = 1.0 - smoothstep(0.03, 0.05, abs(rest.x));
		gap = smoothstep(0.45, 0.6, rib) * (1.0 - spine) * ribs;
	}
	tint *= 1.0 - gap * 0.9;
	float wet = 0.0;
	if (blood > 0.0) {
		float run = 0.5 * sin(rest.x * 31.0 + sin(rest.y * 9.0)) + 0.35 * sin(rest.z * 27.0 + rest.y * 4.0);
		wet = smoothstep(0.3, 0.75, blood * (0.62 + run + 0.3 * hash(floor(rest * 26.0))));
		tint = mix(tint, vec3(0.085, 0.001, 0.003), wet * 0.95);
	}
	tint = mix(tint, tint * 0.35 + glow_color * 0.1, ghost);

	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = mix(tint, flash_color, flash * 0.7);
	ROUGHNESS = mix(0.9, 0.38, wet);
	SPECULAR = mix(0.2, 0.45, wet);
	vec3 light = glow_color * edge * (rim + ghost * 1.4 + climbing * 1.3);
	if (part_id == 2) {
		float eyes = 1.0 - smoothstep(0.022, 0.045, length(vec2(abs(rest.x) - 0.06, (rest.y - 1.69) * 1.5)));
		light += glow_color * eyes * step(rest.z, -0.05) * (eye_glow + ghost) * 3.0;
	}
	float core = 1.0 - smoothstep(0.02, 0.24, distance(rest * vec3(1.0, 0.8, 0.3), vec3(0.0, 1.016, 0.0)));
	light += glow_color * core * core_glow * (1.6 + 0.6 * sin(TIME * 4.0)) * (part_id == 1 ? 1.0 : 0.0) * (0.35 + gap);
	EMISSION = light + flash_color * flash * 0.4;
}
