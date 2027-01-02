// Draws an enemy body and moves it. Everything a state does to a body is here:
// wounds, lost limbs, open armor, fire, ice and the marks of the Soul school.
//
// Included by mannequin.gdshader (the plain body) and enemy_body.gdshader
// (painted bodies with ink shadows, which define INK first). For the dead there is
// enemy_body_pierced.gdshader, which defines PIERCED: a hole through the chest.
//
// Used by the horde's MultiMeshes, the cheap death pieces, ragdoll parts and
// bosses. A painted body has its colours in COLOR, and the tint of the
// enemy is multiplied with it. Per-instance data comes from the MultiMesh:
//   COLOR            rgb = the enemy's tint, a = how bloody it is (0 to 1)
//   INSTANCE_CUSTOM  x = walk phase (radians)
//                    y = three numbers in one: swing amount (0 to 1, 0 for
//                    the dead) + 2 x the blow (0 to 63: the arm goes up until
//                    32, then comes down) + 128 x a number of its own, so
//                    that it keeps its spots
//                    z = hit flash (0 to 1) + 2 x the paint of the school
//                    that hit (its number + 1, or 0 for none)
//                    w = missing limbs (a bit mask,
//                    one bit per MannequinSpec.Part, then four bits for
//                    the open armor sides of heavy enemies, see ArmorSides,
//                    then four bits for how far it has burned, 0 to 15,
//                    four for how much ice covers it, 0 to 15, and three
//                    for the cracks in that ice, see IceRules, and two for
//                    the Soul school: 1 Marked, 2 turning grey, 3 Fading,
//                    see MarkRules)
// Each vertex stores its body part in UV2.x (see MannequinSpec.Part). 7 is a
// thing held in the right hand, and 8 is a shield. UV2.y is how loosely it
// hangs, from 0 to 1, plus 0 to 15 for how much it glows. A shield that is
// broken has bit 7 of the missing limbs.
// Where the joints are, on the right side. The left one is its mirror image.
#include "res://shaders/psx/surface.gdshaderinc"

uniform vec3 neck = vec3(0.0, 1.52, 0.0);
uniform vec3 shoulder = vec3(0.31, 1.45, 0.0);
uniform vec3 elbow = vec3(0.31, 1.1, 0.0);
uniform vec3 hip = vec3(0.11, 0.8, 0.0);
uniform vec3 knee = vec3(0.11, 0.4, 0.0);
// How the body moves. See BodyKind, which has the same names and says more.
uniform float arm_swing = 0.75;
uniform float arm_lift = 0.0;
uniform float arm_spread = 0.0;
uniform float arm_flail = 0.0;
uniform float elbow_bend = 0.0;
uniform float leg_swing = 0.75;
uniform float knee_bend = 0.0;
uniform float hop = 0.0;
uniform float sway = 0.0;
uniform float nod = 0.0;
uniform float flop = 0.0;
uniform float strike_lift = 0.0;
uniform float strike_both = 0.0;
uniform float strike_lean = 0.0;
uniform float flinch = 0.0;
uniform bool has_shield = false;
// How bright eyes, candles and lava are. A boss changes it as it fights.
uniform float glow_strength = 1.5;
// The middle of the piece, measured from the feet. Pieces are built around
// their own middle. See MannequinMesh.
uniform vec3 piece_origin = vec3(0.0);
uniform vec3 flash_color : source_color = vec3(1.0, 0.86, 0.72);
// The middle and core paint of every school. See SchoolPaint.
uniform vec3 hit_mids[11];
uniform vec3 hit_cores[11];
uniform vec3 blood_color : source_color = vec3(0.25, 0.016, 0.014);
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
uniform int single_flash_school = 0;
uniform float single_blood = 0.0;
uniform int single_missing = 0;

#ifdef INK
// 0 on the dark floors, where shade is nearly ink, and 1 in daylight. There
// the paint, which is mixed for the dark, is lighter too. ForestWeather sets
// it.
global uniform float body_day;
const float NIGHT_SHADE = 0.62;
const float DAY_PAINT = 3.1;
uniform float lit_strength = 0.95;
#endif

#ifdef PIERCED
// The middle of the chest, in the same space as the piece, and the radius of a hole.
uniform vec3 hole_middle = vec3(0.0);
uniform float hole_size = 0.12;
// Which way the hole goes: 0 for none, else 1 + its angle around the up axis. In a
// MultiMesh it is INSTANCE_CUSTOM.x, as the dead do not walk.
uniform float single_hole = 0.0;
// How much its edge still glows.
uniform float hole_heat = 0.45;
varying flat float hole;
#endif

varying float flash;
varying flat int flash_school;
varying float is_head;
varying float blood;
varying vec3 rest;
varying vec3 rest_facing;
varying float glow;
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

// Turns a point and its normal around a joint, forward for a hanging limb.
void swing_at(vec3 joint, float angle, inout vec3 point, inout vec3 normal) {
	float c = cos(angle);
	float s = sin(angle);
	vec3 p = point - joint;
	point = joint + vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
	normal = vec3(normal.x, normal.y * c - normal.z * s, normal.y * s + normal.z * c);
}

// The same, out to the right for a hanging limb.
void spread_at(vec3 joint, float angle, inout vec3 point, inout vec3 normal) {
	float c = cos(angle);
	float s = sin(angle);
	vec3 p = point - joint;
	point = joint + vec3(p.x * c - p.y * s, p.x * s + p.y * c, p.z);
	normal = vec3(normal.x * c - normal.y * s, normal.x * s + normal.y * c, normal.z);
}

// Moves one point of the body: the walk, the blow and the flinch. `alive` is 0
// for the dead, who keep the shape they were made in. `looseness` is UV2.y and
// `hit` the flash.
// `held` is 1 for a thing in the hand, which turns with the whole forearm.
void move_body(int part, float held, float looseness, float phase, float alive, float strike, float hit, inout vec3 point, inout vec3 normal) {
	float raise = smoothstep(0.0, 0.5, strike) * (1.0 - smoothstep(0.5, 0.64, strike));
	float slash = smoothstep(0.5, 0.64, strike) * (1.0 - smoothstep(0.72, 1.0, strike));
	float side = (part == 3 || part == 5) ? -1.0 : 1.0;
	vec3 mirror = vec3(side, 1.0, 1.0);
	if (part == 2) {
		swing_at(neck, alive * nod * sin(phase * 2.0), point, normal);
	}
	if (part == 3 || part == 4) {
		float share = part == 4 ? 1.0 : strike_both;
		float angle = arm_lift - side * sin(phase) * arm_swing;
		angle = mix(mix(angle, strike_lift, raise * share), 0.5, slash * share);
		float bend = elbow_bend * (1.0 - 0.7 * slash * share) * max(held, smoothstep(0.06, -0.06, point.y - elbow.y));
		swing_at(elbow * mirror, alive * bend, point, normal);
		swing_at(shoulder * mirror, alive * angle, point, normal);
		float out_angle = arm_spread + arm_flail * (0.5 + 0.5 * sin(phase * 2.0 + side * 1.3));
		spread_at(shoulder * mirror, alive * out_angle * side * (1.0 - max(raise, slash) * share), point, normal);
	}
	if (part == 5 || part == 6) {
		// The knee folds while the leg comes forward.
		float bend = knee_bend * max(side * cos(phase), 0.0) * smoothstep(0.06, -0.06, point.y - knee.y);
		swing_at(knee * mirror, -alive * bend, point, normal);
		swing_at(hip * mirror, alive * side * sin(phase) * leg_swing, point, normal);
	}
	// Loose parts trail behind the hop.
	float loose = alive * flop * looseness;
	point.y += loose * sin(phase * 2.0 - 1.1);
	point.z += loose * (0.6 + 0.4 * sin(phase * 2.0 + 0.6));
	// The whole body.
	float above = max(point.y - hip.y, 0.0);
	point.z += above * (alive * strike_lean * (raise * 0.6 - slash) + flinch * hit);
	point.y += alive * hop * abs(sin(phase));
	point.x += point.y * alive * sway * sin(phase);
}

// The flat direction from the middle line of a part to a point of it.
vec3 get_way_out(int part, vec3 point) {
	vec3 middle = vec3(0.0);
	if (part == 2) { middle = neck; }
	if (part == 3 || part == 4) { middle = elbow; }
	if (part == 5 || part == 6) { middle = knee; }
	if (part == 3 || part == 5) { middle.x = -middle.x; }
	vec2 away = point.xz - middle.xz;
	return vec3(away.x, 0.0, away.y) / max(length(away), 0.05);
}

void vertex() {
#ifdef RIG
	// BossRig turns the joints of a boss. A joint only brings its glow.
	int code = 1;
	int part = 1;
	glow = 1.0 - UV.y;
#else
	int code = int(UV2.x + 0.5);
	int part = code;
	if (code == 7) { part = 4; }
	if (code == 8) { part = 1; }
	glow = floor(UV2.y) / 15.0;
#endif
	flash = mod(INSTANCE_CUSTOM.z, 2.0);
	flash_school = int(INSTANCE_CUSTOM.z * 0.5);
	blood = COLOR.a;
	missing = int(round(INSTANCE_CUSTOM.w));
	float number = floor(INSTANCE_CUSTOM.y / 128.0);
	float strike = floor(mod(INSTANCE_CUSTOM.y, 128.0) * 0.5) / 63.0;
	seed = number > 0.0 ? number * 0.65 : fract(float(INSTANCE_ID) * 0.37) * 20.0;
	if (use_single_tint) {
		flash = single_flash;
		flash_school = single_flash_school;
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
	rest_facing = NORMAL;
#ifdef PIERCED
	hole = part == 1 ? (use_single_tint ? single_hole : INSTANCE_CUSTOM.x) : 0.0;
#endif

#ifndef RIG
	move_body(part, float(code == 7), fract(UV2.y), INSTANCE_CUSTOM.x, mod(INSTANCE_CUSTOM.y, 2.0), strike, flash, VERTEX, NORMAL);
#endif
	// Thick ice makes the body lumpy.
	vec3 swell = NORMAL;
#ifdef INK
	// Flat faces have a normal each. Pushed along those they would come apart.
	swell = get_way_out(part, rest);
#endif
	VERTEX += swell * smoothstep(0.6, 1.0, iced) * (0.012 + 0.05 * hash(floor(rest * 7.0) + seed));
	// A missing limb is folded into a single point, so nothing is drawn.
	if ((missing & (1 << part)) != 0 || (code == 8 && (missing & 128) != 0)) {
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
	if (has_shield || sides == 0 || rest.y < 0.72 || rest.y > 1.54) {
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
#ifdef PIERCED
	// How far from the edge of the hole, in times its size. Below 0 is the hole.
	float off_hole = 100.0;
	if (hole > 0.0) {
		vec3 way = vec3(sin(hole - 1.0), 0.0, cos(hole - 1.0));
		vec3 from = rest - hole_middle;
		off_hole = length(from - way * dot(from, way)) / hole_size - 1.0;
		off_hole += (noise(rest * 26.0 + seed) - 0.5) * 0.45;
		if (off_hole < 0.0) {
			discard;
		}
	} else if (!FRONT_FACING) {
		discard;
	}
#endif
	vec3 tint = COLOR.rgb;
	if (use_single_tint) {
		tint *= single_tint;
	}
#ifdef INK
	// No two in a crowd are quite the same shade.
	tint *= (0.86 + 0.28 * fract(seed * 1.7)) * mix(1.35, DAY_PAINT, body_day);
	// Worn cloth, hide and scratched iron. What is gray in the paint is iron.
	float tint_high = max(tint.r, max(tint.g, tint.b));
	float gray = 1.0 - (tint_high - min(tint.r, min(tint.g, tint.b))) / max(tint_high, 0.001);
	vec2 grain_at = surface_plane(rest * 1.35 + seed, rest_facing);
	vec3 hide = surface(LEATHER, grain_at) * mix(vec3(1.0), surface(PLASTER, grain_at * 0.7), 0.4);
	tint *= mix(hide, surface(METAL, grain_at) * mix(vec3(1.0), surface(PLASTER, grain_at), 0.45), smoothstep(0.80, 0.95, gray));
	// Painted shade: dirt at the feet, and light from above on the shoulders.
	tint *= mix(0.58, 1.10, smoothstep(0.0, 1.45, rest.y)) * mix(0.82, 1.08, rest_facing.y * 0.5 + 0.5);
#else
	// A lighter head makes the facing direction easier to read in a crowd.
	tint = mix(tint, tint * 1.5 + 0.08, is_head);
	tint *= 0.82 + 0.3 * noise(rest * 9.0 + seed);
#endif

	// Wounds spread over the body as its health falls.
	float wound = smoothstep(1.02 - blood * 0.85, 1.12 - blood * 0.85, noise(rest * 6.5 + seed) * 0.75 + noise(rest * 17.0 + seed) * 0.35);
	wound = max(wound, stump(2, neck));
	wound = max(wound, stump(3, shoulder * vec3(-0.78, 0.98, 1.0)));
	wound = max(wound, stump(4, shoulder * vec3(0.78, 0.98, 1.0)));
	wound = max(wound, stump(5, hip * vec3(-1.0, 1.0, 1.0)));
	wound = max(wound, stump(6, hip));

	float bare = opening();
	wound = max(wound, bare);
	// A hit lights the whole body for an instant, in the paint of its school.
	// Then the light shrinks to the edge. A crowd that is hit at once stays a
	// crowd that way, and does not turn into one white shape.
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float lit = step(0.01, flash) * (1.0 - smoothstep(flash * 0.82 - 0.04, flash * 0.82 + 0.02, facing));
	vec3 light = flash_color;
	if (flash_school > 0) {
		// Darker at its rim, so that the body keeps its shape.
		light = mix(hit_mids[flash_school - 1] * 0.62, hit_cores[flash_school - 1], smoothstep(0.3, 0.8, facing + flash * 0.3 - 0.1));
	}
	ALBEDO = mix(mix(tint, blood_color, wound), light, lit * 0.5);
	ALBEDO = mix(ALBEDO, opening_color, bare * 0.8 * (1.0 - lit));
	ROUGHNESS = mix(0.85, 0.35, wound);
	SPECULAR = mix(0.3, 0.6, wound);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
#ifdef INK
	rim *= 0.22;
	AO = mix(NIGHT_SHADE, 1.0, body_day);
#endif
	EMISSION = opening_color * bare * 0.3 + light * lit * 0.12 + rim_color * rim * rim_strength * (1.0 - wound) * 0.4;

	// Eyes, candles and lava shine by themselves, a little unsteadily.
	if (glow > 0.0) {
		float flicker = 0.88 + 0.12 * sin(TIME * 6.0 + seed * 5.0 + rest.y * 3.0);
		EMISSION += COLOR.rgb * glow * glow_strength * flicker * (1.0 - wound);
	}

	// A burning body turns to coal from the outside in. Embers glow in a few
	// thin cracks. Any more, and a burning crowd looks like leopard skin.
	if (burnt > 0.0) {
		float grain = noise(rest * 5.0 + seed) * 0.65 + noise(rest * 13.0 + seed) * 0.35;
		float coal = smoothstep(0.85 - burnt * 0.9, 1.0 - burnt * 0.8, grain);
		float vein = 1.0 - smoothstep(0.0, 0.045, abs(noise(rest * 7.0 + seed * 2.0) - 0.5));
		vein *= smoothstep(0.52, 0.66, noise(rest * 2.6 + seed * 3.0));
		float breath = 0.55 + 0.45 * sin(TIME * 4.0 + seed * 3.0 + rest.y * 5.0);
		ALBEDO = mix(ALBEDO, vec3(0.018, 0.014, 0.012), coal * 0.82);
		ROUGHNESS = mix(ROUGHNESS, 0.95, coal);
		EMISSION = mix(EMISSION, vec3(0.0), coal * (1.0 - lit));
		EMISSION += vec3(1.0, 0.24, 0.03) * (vein * coal * breath * 1.5 + (1.0 - coal) * 0.1 + rim * 0.35);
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
		EMISSION = mix(EMISSION, ice * 0.06 + ice_pale * edge * 0.28, cover) + light * lit * 0.3;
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
		float gray = dot(ALBEDO, vec3(0.3, 0.55, 0.15));
		float ash = 0.07 + 0.09 * noise(rest * 11.0 + seed) + gray * 0.1;
		ALBEDO = mix(ALBEDO, vec3(ash * 0.88, ash, ash * 1.04), faded * 0.94);
		ROUGHNESS = mix(ROUGHNESS, 1.0, faded);
		SPECULAR = mix(SPECULAR, 0.05, faded);
		EMISSION = mix(EMISSION, EMISSION * 0.25, faded) + vec3(0.012, 0.016, 0.017) * faded + soul_color * rim * 0.12 * faded + light * lit * 0.25;
	}
#ifdef PIERCED
	if (hole > 0.0) {
		// Black around the hole, and a few burns that run out from it.
		float soot = 1.0 - smoothstep(0.5, 1.9, off_hole + (noise(rest * 11.0 + seed) - 0.5) * 1.3);
		float ember = exp(-off_hole * off_hole / 0.016);
		float vein = 1.0 - smoothstep(0.0, 0.05, abs(noise(rest * 15.0 + seed) - 0.5));
		ember += vein * soot * 0.22;
		if (!FRONT_FACING) {
			soot = 1.0;
			ember *= 0.5;
		}
		ember *= hole_heat * (0.8 + 0.2 * sin(TIME * 5.0 + rest.y * 20.0 + seed));
		ALBEDO = mix(ALBEDO, vec3(0.012, 0.01, 0.01), soot * 0.94);
		ROUGHNESS = mix(ROUGHNESS, 1.0, soot);
		EMISSION = EMISSION * (1.0 - soot) + vec3(1.0, 0.27, 0.04) * ember * 1.7;
	}
#endif
#ifdef OUTLINE
	// Only for the pictures of tests/run_looks.sh.
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	EMISSION = vec3(0.0);
#endif
}

#ifdef INK
// Soft, natural light, the same as on the ground they stand on. See
// forest_light.gdshaderinc.
void light() {
	float facing = dot(NORMAL, LIGHT);
	float lit = clamp(facing * 0.78 + 0.22, 0.0, 1.0) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * lit * lit_strength / PI;
	// Only wet blood and ice shine.
	float shine = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), mix(90.0, 6.0, ROUGHNESS));
	SPECULAR_LIGHT += LIGHT_COLOR * lit * shine * (1.0 - smoothstep(0.3, 0.7, ROUGHNESS)) * 0.12;
}
#endif
