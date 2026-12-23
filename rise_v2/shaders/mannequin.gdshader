// Draws the placeholder enemy body and swings its arms and legs.
//
// Used by the horde's MultiMesh, the cheap death pieces, ragdoll parts and
// the player. Per-instance data comes from the MultiMesh:
//   COLOR            rgb = the enemy's tint, a = how bloody it is (0 to 1)
//   INSTANCE_CUSTOM  x = walk phase (radians), y = swing amount (0 to 1),
//                    z = hit flash (0 to 1), w = missing limbs (a bit mask,
//                    one bit per MannequinSpec.Part, then four bits for
//                    the open armor sides of heavy enemies, see ArmorSides,
//                    then four bits for how far it has burned, 0 to 15,
//                    four for how much ice covers it, 0 to 15, and three
//                    for the cracks in that ice, see IceRules, and two for
//                    the Soul school: 1 Marked, 2 turning grey, 3 Fading,
//                    see MarkRules)
// Each vertex stores its body part in UV2.x. See MannequinSpec.Part.
// CUSTOM0 is not used: the resting position comes from VERTEX itself.
shader_type spatial;

uniform float arm_pivot_height = 1.45;
uniform float leg_pivot_height = 0.8;
uniform float swing_angle = 0.75;
// The middle of the piece, measured from the feet. Pieces are built around
// their own middle. See MannequinMesh.
uniform vec3 piece_origin = vec3(0.0);
uniform vec3 flash_color : source_color = vec3(1.0, 0.86, 0.72);
uniform vec3 blood_color : source_color = vec3(0.38, 0.008, 0.014);
uniform vec3 opening_color : source_color = vec3(0.5, 0.035, 0.025);
uniform vec3 rim_color : source_color = vec3(0.55, 0.66, 0.9);
uniform float rim_strength = 0.35;
uniform vec3 soul_color : source_color = vec3(0.39, 0.88, 0.69);
uniform vec3 ice_deep : source_color = vec3(0.10, 0.30, 0.44);
uniform vec3 ice_pale : source_color = vec3(0.48, 0.74, 0.88);
// For a single mannequin that is not in a MultiMesh, such as the player.
uniform bool use_single_tint = false;
uniform vec3 single_tint : source_color = vec3(0.8, 0.8, 0.8);
uniform float single_flash = 0.0;
uniform float single_blood = 0.0;
uniform int single_missing = 0;

varying float flash;
varying float is_head;
varying float blood;
varying vec3 rest;
varying flat int missing;
varying flat float seed;
varying flat float burnt;
varying flat float iced;
varying flat float cracked;
varying flat float marked;
varying flat float faded;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(hash(cell), hash(cell + vec3(1.0, 0.0, 0.0)), f.x), mix(hash(cell + vec3(0.0, 1.0, 0.0)), hash(cell + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float high = mix(mix(hash(cell + vec3(0.0, 0.0, 1.0)), hash(cell + vec3(1.0, 0.0, 1.0)), f.x), mix(hash(cell + vec3(0.0, 1.0, 1.0)), hash(cell + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(low, high, f.z);
}

void vertex() {
	int part = int(UV2.x + 0.5);
	flash = INSTANCE_CUSTOM.z;
	blood = COLOR.a;
	missing = int(round(INSTANCE_CUSTOM.w));
	seed = fract(float(INSTANCE_ID) * 0.37) * 20.0;
	if (use_single_tint) {
		flash = single_flash;
		blood = single_blood;
		missing = single_missing;
	}
	burnt = float((missing >> 11) & 15) / 15.0;
	iced = float((missing >> 15) & 15) / 15.0;
	cracked = float((missing >> 19) & 7) / 7.0;
	int soul = (missing >> 22) & 3;
	marked = float(soul == 1);
	faded = float(max(soul - 1, 0)) * 0.5;
	is_head = float(part == 2);
	rest = VERTEX + piece_origin;

	float direction = 0.0;
	float pivot = 0.0;
	if (part == 3) { direction = 1.0; pivot = arm_pivot_height; }
	if (part == 4) { direction = -1.0; pivot = arm_pivot_height; }
	if (part == 5) { direction = -1.0; pivot = leg_pivot_height; }
	if (part == 6) { direction = 1.0; pivot = leg_pivot_height; }

	float angle = sin(INSTANCE_CUSTOM.x) * direction * swing_angle * INSTANCE_CUSTOM.y;
	float c = cos(angle);
	float s = sin(angle);
	vec3 p = VERTEX;
	p.y -= pivot;
	VERTEX = vec3(p.x, p.y * c - p.z * s + pivot, p.y * s + p.z * c);
	NORMAL = vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * s, NORMAL.y * s + NORMAL.z * c);
	// Thick ice makes the body lumpy.
	VERTEX += NORMAL * smoothstep(0.6, 1.0, iced) * (0.012 + 0.05 * hash(floor(rest * 7.0) + seed));
	// A missing limb is folded into a single point, so nothing is drawn.
	if ((missing & (1 << part)) != 0) {
		VERTEX = vec3(0.0, 1.1, 0.0) - piece_origin;
	}
}

float stump(int part, vec3 seam) {
	if ((missing & (1 << part)) == 0) {
		return 0.0;
	}
	return 1.0 - smoothstep(0.12, 0.24, distance(rest, seam));
}

// How much of this point lies on an armor side that has been cut open.
float opening() {
	int sides = (missing >> 7) & 15;
	if (sides == 0 || rest.y < 0.72 || rest.y > 1.54) {
		return 0.0;
	}
	float bare = 0.0;
	if ((sides & 1) != 0) { bare = max(bare, step(rest.z, -0.08)); }
	if ((sides & 2) != 0) { bare = max(bare, step(0.17, rest.x)); }
	if ((sides & 4) != 0) { bare = max(bare, step(0.08, rest.z)); }
	if ((sides & 8) != 0) { bare = max(bare, step(rest.x, -0.17)); }
	return bare * (0.75 + 0.25 * noise(rest * 14.0 + seed));
}

void fragment() {
	vec3 tint = COLOR.rgb;
	if (use_single_tint) {
		tint = single_tint;
	}
	// A lighter head makes the facing direction easier to read in a crowd.
	tint = mix(tint, tint * 1.5 + 0.08, is_head);
	tint *= 0.82 + 0.3 * noise(rest * 9.0 + seed);

	// Wounds spread over the body as its health falls.
	float wound = smoothstep(1.02 - blood * 0.85, 1.12 - blood * 0.85, noise(rest * 6.5 + seed) * 0.75 + noise(rest * 17.0 + seed) * 0.35);
	wound = max(wound, stump(2, vec3(0.0, 1.52, 0.0)));
	wound = max(wound, stump(3, vec3(-0.24, 1.42, 0.0)));
	wound = max(wound, stump(4, vec3(0.24, 1.42, 0.0)));
	wound = max(wound, stump(5, vec3(-0.11, 0.80, 0.0)));
	wound = max(wound, stump(6, vec3(0.11, 0.80, 0.0)));

	float bare = opening();
	wound = max(wound, bare);
	ALBEDO = mix(mix(tint, blood_color, wound), flash_color, flash * 0.6);
	ALBEDO = mix(ALBEDO, opening_color, bare * 0.8 * (1.0 - flash));
	ROUGHNESS = mix(0.85, 0.25, wound);
	SPECULAR = mix(0.3, 0.6, wound);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = opening_color * bare * 0.3 + flash_color * flash * 0.3 + rim_color * rim * rim_strength * (1.0 - wound) * 0.4;

	// A burning body turns to coal from the outside in. Embers glow in the
	// cracks.
	if (burnt > 0.0) {
		float grain = noise(rest * 5.0 + seed) * 0.65 + noise(rest * 13.0 + seed) * 0.35;
		float coal = smoothstep(0.85 - burnt * 0.9, 1.0 - burnt * 0.8, grain);
		float vein = 1.0 - smoothstep(0.0, 0.11, abs(noise(rest * 9.0 + seed * 2.0) - 0.5));
		float breath = 0.55 + 0.45 * sin(TIME * 4.0 + seed * 3.0 + rest.y * 5.0);
		ALBEDO = mix(ALBEDO, vec3(0.018, 0.014, 0.012), coal * 0.95);
		ROUGHNESS = mix(ROUGHNESS, 0.95, coal);
		EMISSION = mix(EMISSION, vec3(0.0), coal * (1.0 - flash));
		EMISSION += vec3(1.0, 0.24, 0.03) * (vein * coal * breath * 1.5 + (1.0 - coal) * 0.12 + rim * 0.5);
	}

	// Ice creeps over the body from the feet up. A Chilled one only wears
	// rime. Brittle ice cracks as it fills.
	if (iced > 0.0) {
		float rime = noise(rest * 7.0 + seed) * 0.6 + noise(rest * 19.0 + seed) * 0.4;
		float cover = smoothstep(0.0, 0.3, iced * 1.5 - rime * 0.55 - rest.y * 0.3 * (1.0 - iced));
		// The flat faces of a crystal, each a little lighter or darker.
		float face = hash(floor(rest * vec3(5.0, 3.5, 5.0) + noise(rest * 3.0 + seed) * 1.4) + seed);
		vec3 ice = mix(ice_deep, ice_pale, face * 0.45 + rime * 0.25);
		ice = mix(ice, ALBEDO * 0.8 + ice_deep * 0.4, 0.35);
		float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		ALBEDO = mix(mix(ALBEDO, ice, cover * smoothstep(0.1, 0.75, iced)), ice_pale, cover * 0.12);
		ROUGHNESS = mix(ROUGHNESS, 0.12 + 0.3 * rime, cover);
		SPECULAR = mix(SPECULAR, 0.85, cover);
		EMISSION = mix(EMISSION, ice * 0.06 + ice_pale * edge * 0.28, cover) + flash_color * flash * 0.3;
		if (cracked > 0.0) {
			float line = abs(noise(rest * 4.5 + seed) - 0.5);
			line = min(line, abs(noise(rest * 9.0 + seed * 1.7) - 0.5) * 1.6);
			float crack = 1.0 - smoothstep(0.0, 0.015 + 0.05 * cracked, line);
			crack *= step(noise(rest * 2.2 + seed), cracked * 1.15);
			ALBEDO = mix(ALBEDO, vec3(1.0), crack);
			EMISSION += vec3(0.55, 0.88, 1.0) * crack * (0.4 + cracked * 0.9);
		}
	}

	// Marked: a pale outline. Fading: the colour drains out of the body and
	// only ash is left, whatever else is wrong with it.
	if (marked > 0.0) {
		EMISSION += soul_color * rim * 0.75;
	}
	if (faded > 0.0) {
		float light = dot(ALBEDO, vec3(0.3, 0.55, 0.15));
		float ash = 0.07 + 0.09 * noise(rest * 11.0 + seed) + light * 0.1;
		ALBEDO = mix(ALBEDO, vec3(ash * 0.88, ash, ash * 1.04), faded * 0.94);
		ROUGHNESS = mix(ROUGHNESS, 1.0, faded);
		SPECULAR = mix(SPECULAR, 0.05, faded);
		EMISSION = mix(EMISSION, EMISSION * 0.25, faded) + vec3(0.012, 0.016, 0.017) * faded + soul_color * rim * 0.12 * faded + flash_color * flash * 0.25;
	}
}
