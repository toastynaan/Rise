// Draws and moves the player's dead: the bodies of art_source/necromancy/.
// RaisedBodies makes the material, and ArmyRenderer fills in the numbers of each.
//
// Per vertex:   COLOR    its paint. Whatever glows is green there and gets the
//                        colour of the fire here
//               UV2.x    the body part, see MannequinSpec.Part. 7 is what it carries
//               UV2.y    how loosely it hangs (0 to 1) + how much it glows (0 to 15)
// Per summon:   COLOR    rgb = tint. a = 1 for the standing army, less for the
//                        passing dead, who are shadows
//               INSTANCE_CUSTOM  x = walk phase, y = swing amount, z = hit flash,
//                        w = pose: 0 to 1 is a strike from start to end, 1 to 2 is
//                        climbing out of the floor (2 = just begun)
// SpectralBlades follows the right arm with the same numbers.
shader_type spatial;

#include "res://schools/necromancy/shared/soul_fire.gdshaderinc"


// The joints on its right. The left ones are their mirror image. Set by RaisedBodies.
uniform vec3 neck = vec3(0.0, 1.49, 0.0);
uniform vec3 shoulder = vec3(0.25, 1.41, 0.0);
uniform vec3 elbow = vec3(0.3, 1.08, 0.0);
uniform vec3 hip = vec3(0.11, 0.83, 0.0);
uniform vec3 knee = vec3(0.14, 0.44, 0.0);
uniform vec3 hand = vec3(0.31, 0.74, 0.0);

// 0 slashes with the right arm, 1 draws a bow, 2 stabs with both arms, 3 brings one
// heavy weapon down with both, 4 cuts crosswise with both, 5 holds up the right hand
// and throws a spell with it.
uniform int strike_kind : hint_range(0, 5) = 0;
// How far the hands bend down in the middle of the strikes 3 and 4, in radians. It
// makes a blade point at whoever it hits.
uniform float wrist = 0.0;
// How it holds its arms while it walks, in radians.
uniform float right_lift = 0.0;
uniform float right_bend = 1.75;
uniform float left_lift = 0.0;
uniform float left_bend = 0.5;
uniform float arm_spread = 0.1;
uniform float arm_swing = 0.3;
uniform float leg_swing = 0.8;
uniform float knee_bend = 0.9;
// How far it bends forward, in meters at the head.
uniform float crouch = 0.08;
uniform float hop = 0.05;
uniform float flop = 0.14;

uniform vec3 fire_color : source_color = vec3(0.06, 0.855, 0.445);
uniform vec3 fire_hot : source_color = vec3(0.485, 1.0, 0.69);
uniform float fire_strength = 1.15;
uniform float rim = 0.5;
// How much of the body is soaked in blood that runs down it.
uniform float blood = 0.0;
uniform vec3 flash_color : source_color = vec3(0.45, 1.0, 0.72);

const float DAY_PAINT = 1.5;

varying float glow;
varying float ghost;
varying float flash;
varying float climbing;
varying float body_size;
varying vec3 rest;

void swing_at(vec3 joint, float angle, inout vec3 point, inout vec3 normal) {
	float c = cos(angle);
	float s = sin(angle);
	vec3 p = point - joint;
	point = joint + vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
	normal = vec3(normal.x, normal.y * c - normal.z * s, normal.y * s + normal.z * c);
}

void spread_at(vec3 joint, float angle, inout vec3 point, inout vec3 normal) {
	float c = cos(angle);
	float s = sin(angle);
	vec3 p = point - joint;
	point = joint + vec3(p.x * c - p.y * s, p.x * s + p.y * c, p.z);
	normal = vec3(normal.x * c - normal.y * s, normal.x * s + normal.y * c, normal.z);
}

void turn_at(vec3 joint, float angle, inout vec3 point, inout vec3 normal) {
	float c = cos(angle);
	float s = sin(angle);
	vec3 p = point - joint;
	point = joint + vec3(p.x * c + p.z * s, p.y, -p.x * s + p.z * c);
	normal = vec3(normal.x * c + normal.z * s, normal.y, -normal.x * s + normal.z * c);
}

// The arm of `side` (1 is right). x = at the shoulder, y = at the elbow, z = out.
vec3 get_arm(float side, float t, float walk, float moving) {
	float swing = sin(walk) * arm_swing * side * moving;
	vec3 held = side > 0.0 ? vec3(right_lift + swing, right_bend, arm_spread) : vec3(left_lift + swing, left_bend, arm_spread);
	if (t <= 0.0) {
		return held;
	}
	float back = 1.0 - smoothstep(0.8, 1.0, t);
	vec3 struck = held;
	if (strike_kind == 0) {
		// Up over the shoulder, then down across the body.
		float up = smoothstep(0.0, 0.36, t);
		float down = smoothstep(0.38, 0.52, t);
		if (side > 0.0) {
			struck = mix(mix(held, vec3(1.9, 1.15, 0.55), up), vec3(0.75, 0.0, -0.42), down);
		} else {
			struck = mix(mix(held, vec3(0.7, 0.9, 0.2), up), vec3(-0.5, 0.6, 0.35), down);
		}
	} else if (strike_kind == 1) {
		// The bow goes up, the other hand pulls the string to the cheek and lets go.
		float up = smoothstep(0.0, 0.2, t);
		float pull = smoothstep(0.12, 0.44, t);
		float let_go = smoothstep(0.5, 0.56, t);
		if (side > 0.0) {
			vec3 drawn = mix(vec3(1.35, 0.35, -0.3), vec3(1.05, 1.75, 0.35), pull);
			struck = mix(held, mix(drawn, vec3(0.6, 1.5, 0.8), let_go), up);
		} else {
			struck = mix(held, vec3(1.5, 0.0, 0.0), up);
		}
	} else if (strike_kind == 2) {
		float up = smoothstep(0.0, 0.28, t);
		float down = smoothstep(0.3, 0.44, t);
		struck = mix(mix(held, vec3(2.2, 0.9, 0.55), up), vec3(0.95, 0.1, -0.3), down);
	} else if (strike_kind == 3) {
		// Far over the head, a moment of waiting, then down with the whole weight.
		float up = smoothstep(0.0, 0.3, t);
		float down = smoothstep(0.4, 0.52, t);
		struck = mix(mix(held, vec3(2.55, 0.85, side > 0.0 ? 0.05 : -0.1), up), vec3(0.95, 0.1, side > 0.0 ? -0.22 : -0.34), down);
	} else if (strike_kind == 4) {
		// Both arms wide, then across each other.
		float up = smoothstep(0.0, 0.28, t);
		float down = smoothstep(0.32, 0.46, t);
		struck = mix(mix(held, vec3(1.75, 0.95, 1.05), up), vec3(1.05, 0.2, side > 0.0 ? -0.62 : -0.5), down);
	} else {
		float up = smoothstep(0.0, 0.3, t);
		float throw_it = smoothstep(0.4, 0.52, t);
		if (side > 0.0) {
			struck = mix(mix(held, vec3(2.35, 0.75, 0.4), up), vec3(1.5, 0.1, 0.05), throw_it);
		} else {
			struck = mix(held, vec3(left_lift + 0.25, left_bend + 0.1, arm_spread * 1.6), up);
		}
	}
	return mix(held, struck, back);
}

// How far the hands are bent at a moment of the strike.
float get_wrist(float t) {
	return -wrist * smoothstep(0.38, 0.5, t) * (1.0 - smoothstep(0.78, 1.0, t));
}

void vertex() {
	int code = int(UV2.x + 0.5);
	bool is_carried = code == 7;
	int part = code;
	if (is_carried) {
		part = strike_kind == 1 ? 3 : 4;
	}
	glow = floor(UV2.y) / 15.0;
	float loose = fract(UV2.y);
	ghost = 1.0 - COLOR.a;
	flash = INSTANCE_CUSTOM.z;
	rest = VERTEX;
	body_size = clamp(length(MODEL_MATRIX[0].xyz), 1.0, 1.8);
	float walk = INSTANCE_CUSTOM.x;
	float pose = INSTANCE_CUSTOM.w;
	climbing = clamp(pose - 1.0, 0.0, 1.0);
	float strike = pose <= 1.0 ? pose : 0.0;
	float side = (part == 3 || part == 5) ? -1.0 : 1.0;
	vec3 mirror = vec3(side, 1.0, 1.0);

	if (part == 3 || part == 4) {
		vec3 arm = get_arm(side, strike, walk, INSTANCE_CUSTOM.y);
		// Clawing upward, hand over hand.
		arm = mix(arm, vec3(2.75 + 0.35 * sin(climbing * 18.0 + side * 1.6), 0.25, 0.1), smoothstep(0.0, 0.25, climbing));
		if (is_carried && strike_kind == 1) {
			// The bow stays upright in a hand that goes up. Only the string moves.
			vec3 grip = hand * mirror;
			vec3 from_grip = VERTEX - grip;
			float middle = (1.0 - smoothstep(0.0, 0.12, abs(from_grip.y))) * step(0.5, glow);
			from_grip.z += middle * 0.42 * smoothstep(0.12, 0.44, strike) * (1.0 - smoothstep(0.5, 0.54, strike));
			vec3 no_normal = vec3(0.0);
			swing_at(elbow * mirror, arm.y, grip, no_normal);
			swing_at(shoulder * mirror, arm.x, grip, no_normal);
			spread_at(shoulder * mirror, arm.z * side, grip, no_normal);
			VERTEX = grip;
			vec3 none = vec3(0.0);
			swing_at(none, (arm.x + arm.y) * 0.25 * (1.0 - smoothstep(0.0, 0.2, strike) * (1.0 - smoothstep(0.8, 1.0, strike))), from_grip, NORMAL);
			VERTEX += from_grip;
		} else {
			if (strike_kind == 3 || strike_kind == 4) {
				// The hand, and whatever is ahead of it, which is a weapon.
				float held = max(smoothstep(0.10, 0.06, VERTEX.y - hand.y), smoothstep(0.05, 0.08, hand.z - VERTEX.z) * step(VERTEX.y, hand.y + 0.25));
				swing_at(vec3(hand.x * side, hand.y + 0.05, hand.z), get_wrist(strike) * (is_carried ? 1.0 : held), VERTEX, NORMAL);
			}
			float below = is_carried ? 1.0 : smoothstep(0.05, -0.05, rest.y - elbow.y);
			swing_at(elbow * mirror, arm.y * below, VERTEX, NORMAL);
			swing_at(shoulder * mirror, arm.x, VERTEX, NORMAL);
			spread_at(shoulder * mirror, arm.z * side, VERTEX, NORMAL);
		}
	}
	if (part == 5 || part == 6) {
		float bend = knee_bend * max(side * cos(walk), 0.0) * INSTANCE_CUSTOM.y + crouch * 1.6;
		swing_at(knee * mirror, -bend * smoothstep(0.06, -0.06, VERTEX.y - knee.y), VERTEX, NORMAL);
		swing_at(hip * mirror, mix(side * -0.16, side * sin(walk) * leg_swing, INSTANCE_CUSTOM.y) + crouch * 0.9, VERTEX, NORMAL);
	}
	// The body turns into a blow: away from it first, then with it.
	if (strike > 0.0 && part != 5 && part != 6) {
		float back = 1.0 - smoothstep(0.8, 1.0, strike);
		float twist = strike_kind == 0 ? mix(-0.55 * smoothstep(0.0, 0.36, strike), 0.6, smoothstep(0.38, 0.52, strike)) : 0.0;
		twist = strike_kind == 1 ? -0.4 * smoothstep(0.0, 0.2, strike) : twist;
		twist = strike_kind == 5 ? mix(-0.3 * smoothstep(0.0, 0.3, strike), 0.4, smoothstep(0.4, 0.52, strike)) : twist;
		turn_at(vec3(0.0), twist * back, VERTEX, NORMAL);
		VERTEX.z -= max(VERTEX.y - hip.y, 0.0) * (strike_kind == 3 ? 0.42 : 0.25) * smoothstep(0.38, 0.52, strike) * back * (strike_kind == 1 ? 0.0 : 1.0);
	}
	VERTEX.y += loose * flop * sin(walk * 2.0 - 1.1) * INSTANCE_CUSTOM.y * 0.6;
	VERTEX.z += loose * flop * (0.7 + 0.5 * sin(walk * 2.0 + rest.x * 6.0) + 0.3 * sin(TIME * 2.3 + rest.x * 9.0));
	VERTEX.z -= max(VERTEX.y - hip.y, 0.0) * crouch * 1.4;
	VERTEX.y += hop * abs(sin(walk)) * INSTANCE_CUSTOM.y - crouch * 0.12;
	// It breathes while it stands.
	VERTEX.y += 0.012 * sin(TIME * 2.6 + float(INSTANCE_ID) * 1.7) * smoothstep(hip.y, shoulder.y, rest.y) * (1.0 - INSTANCE_CUSTOM.y);
	// What burns is never still.
	if (glow > 0.65 && !is_carried && part != 2) {
		float lick = soul_zigzag(TIME * 2.2 + rest.y * 3.0 + rest.x * 5.0 + float(INSTANCE_ID) * 0.37);
		VERTEX += NORMAL * (lick - 0.4) * 0.022;
		VERTEX.y += (lick - 0.5) * 0.03;
	}
}

void fragment() {
	// A body right in front of the camera thins out, so it never hides the fight.
	float near = smoothstep(1.4 * body_size, 3.6 * body_size, length(VERTEX));
	if (paint_hash(floor(FRAGCOORD.xy)) > near) {
		discard;
	}
	float shade = smoothstep(0.1, 0.5, ghost);
	// A passing one frays from the feet up.
	float cloud = paint_noise(vec2(atan(rest.x, rest.z) * 2.5, rest.y * 6.0 - TIME * 2.2));
	if (shade > 0.0 && cloud > rest.y * 1.7 + 0.22 + (1.0 - shade)) {
		discard;
	}
	float away = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 tint = COLOR.rgb * mix(1.0, DAY_PAINT, body_day);
	// Dirt from the grave at the feet.
	tint *= mix(0.6, 1.0, hard(0.3, rest.y + (paint_noise(rest.xz * 9.0 + rest.y * 4.0) - 0.5) * 0.25));
	float wet = 0.0;
	if (blood > 0.0) {
		float run = 0.5 * sin(rest.x * 31.0 + sin(rest.y * 9.0)) + 0.35 * sin(rest.z * 27.0 + rest.y * 4.0);
		wet = hard(0.52, blood * (0.62 + run)) * step(glow, 0.01);
		tint = mix(tint, vec3(0.2, 0.002, 0.008), wet * 0.95);
	}
	tint = mix(tint, SOUL_BLACK, shade * step(glow, 0.01));
	float is_fire = step(0.01, glow);
	// Only the last sliver, or the flat side of a cape would burn as a whole.
	float edge = hard(0.86, away);
	vec3 light = fire_color * edge * (rim * 0.34 + climbing * 1.2 + shade * 0.55) * (1.0 - is_fire);
	if (is_fire > 0.0) {
		// The mesh says how hot it is, by how green it is painted.
		vec3 fire = mix(fire_color * 0.5, fire_color, hard(0.4, COLOR.g));
		fire = mix(fire, fire_hot, hard(0.85, COLOR.g + 0.12 * sin(TIME * 7.0 + rest.y * 9.0)));
		light += fire * fire_strength * mix(0.5, 1.0, glow);
		tint = vec3(0.0);
	}
	float struck = flash * hard(0.25, away + flash * 0.2);
	ALBEDO = mix(tint, flash_color, struck * 0.55);
	EMISSION = (light + flash_color * struck * 0.25) * soul_light();
	AO = mix(0.45, 1.0, body_day);
	ROUGHNESS = mix(0.9, 0.38, wet);
	SPECULAR = 0.25;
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
