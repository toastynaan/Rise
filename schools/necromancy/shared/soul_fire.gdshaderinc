// The fire of the Necromancy school: emerald, torn into hard points, with a black
// heart and a black border. No soft edge anywhere. Every shader of the school takes
// its colours from here.

#include "res://shaders/paint.gdshaderinc"

const vec3 SOUL_BLACK = vec3(0.0030, 0.0085, 0.0070);
const vec3 SOUL_DEEP = vec3(0.0035, 0.1050, 0.0350);
const vec3 SOUL_GREEN = vec3(0.0030, 0.7000, 0.1250);
const vec3 SOUL_HOT = vec3(0.1700, 1.0000, 0.3600);

// 1 by day, 0 in the dark. See shaders/body.gdshaderinc.
global uniform float body_day;

// How bright the fire may be. In the dark the camera opens up, and the same green
// would bleach to white there.
float soul_light() {
	return mix(0.34, 1.0, body_day);
}

// Up and down in straight lines, from 0 to 1. Its corners are what makes the fire
// look torn.
float soul_zigzag(float x) {
	return abs(fract(x) - 0.5) * 2.0;
}

// How deep inside the fire a point is. Above 0 is fire. `across` goes from -1 to 1,
// `up` from 0 at the foot to 1 at the tips.
float soul_tongues(float across, float up, float number, float age) {
	float heat = -1.0;
	for (int n = 0; n < 3; n++) {
		float own = float(n) * 3.7 + number * 17.0;
		float side = (float(n) - 1.0) * 0.52;
		float tall = mix(0.62, 1.0, soul_zigzag(own * 0.37 + age * 1.3)) * (n == 1 ? 1.0 : 0.72);
		float high = up / max(tall, 0.01);
		float bend = (soul_zigzag(up * 1.9 - age * 2.6 + own) - 0.5) * 0.62 * up;
		bend += (soul_zigzag(up * 5.3 - age * 4.0 + own * 2.0) - 0.5) * 0.20;
		float room = 0.46 * pow(max(1.0 - high, 0.0), 0.75) * mix(0.72, 1.0, smoothstep(0.0, 0.16, high));
		heat = max(heat, (room - abs(across - side * (1.0 - 0.35 * high) - bend)) * 2.4);
	}
	return heat;
}

// Black at the border and in the heart, green between, and a hot line in the green.
// `burnt` from 0 to 1 eats it up from the inside.
vec4 soul_paint(float heat, float burnt) {
	float covered = hard(0.0, heat) * (1.0 - hard(1.02 - burnt * 1.1, heat));
	vec3 tone = mix(SOUL_BLACK, SOUL_DEEP, hard(0.17, heat));
	tone = mix(tone, SOUL_GREEN, hard(0.25, heat));
	tone = mix(tone, SOUL_HOT * 1.15, hard(0.44, heat));
	tone = mix(tone, SOUL_GREEN, hard(0.52, heat));
	tone = mix(tone, SOUL_BLACK, hard(0.60, heat));
	return vec4(tone * covered, covered);
}
