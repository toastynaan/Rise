// Black bone with fire in its cracks: the skull, the spear, the shards, the hands
// and the arrows of art_source/necromancy/bones.py. The paint is in COLOR, and
// 1 - UV.y says how much a point glows. See BoneProps.
shader_type spatial;

#include "res://schools/necromancy/shared/soul_fire.gdshaderinc"

uniform float fire_strength = 1.25;
// Above 0 the fire spreads out of the cracks over the whole bone.
instance uniform float heat = 0.0;
// Only for the hand: below 0 its fingers stand open, at 1 they are a fist.
instance uniform float grip = 0.0;
// True in a batch: each copy then has a colour of its own, and its alpha is the heat.
uniform bool is_batch = false;

varying float glow;
varying float hot;
varying vec3 rest;

// The fingers of the hand begin this high.
const float KNUCKLES = 0.72;

void vertex() {
	glow = clamp(1.0 - UV.y, 0.0, 1.0);
	hot = is_batch ? COLOR.a : heat;
	rest = VERTEX;
	if (grip != 0.0) {
		float turn = -grip * 1.15 * smoothstep(KNUCKLES - 0.06, KNUCKLES + 0.12, VERTEX.y);
		mat2 bend = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
		VERTEX.yz = bend * (VERTEX.yz - vec2(KNUCKLES, 0.0)) + vec2(KNUCKLES, 0.0);
		NORMAL.yz = bend * NORMAL.yz;
	}
}

void fragment() {
	float away = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float is_fire = step(0.01, glow);
	vec3 fire = mix(SOUL_GREEN, SOUL_HOT, hard(0.85, COLOR.g));
	float spread = hard(1.0 - hot, paint_noise(rest.xy * 13.0 + rest.z * 9.0));
	ALBEDO = COLOR.rgb * mix(1.0, 1.5, body_day) * (1.0 - is_fire);
	EMISSION = fire * fire_strength * soul_light() * is_fire;
	EMISSION += (SOUL_GREEN * hard(0.62, away) * 0.4 + SOUL_HOT * spread) * soul_light() * (1.0 - is_fire);
	AO = mix(0.45, 1.0, body_day);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float reach = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		reach = smoothstep(0.4, 0.6, ATTENUATION);
	}
	DIFFUSE_LIGHT += LIGHT_COLOR * smoothstep(0.08, 0.13, facing) * reach / PI;
}
