// What a hit looks like on the body it lands on: a small burst of fire, a splash of
// blood or water, a breath of smoke, or sparks. On a card that turns to the camera. Used by ImpactFx.
// COLOR            r = the school, g = its angle on the screen in radians,
//                  b = 1 for a kill, which is larger and stays longer
// INSTANCE_CUSTOM  x = when it started, y = how long it lasts, z = seed
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"
#include "res://shaders/psx/sprites.gdshaderinc"

// The clock of ImpactFx, in seconds.
uniform float now = 0.0;
// One for each school, and one more for water.
uniform vec3 inks[12];
uniform vec3 deeps[12];
uniform vec3 mids[12];
uniform vec3 cores[12];

varying flat vec4 look;
varying flat float age;
varying flat float seed;

void vertex() {
	look = COLOR;
	age = (now - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.y, 0.001);
	seed = INSTANCE_CUSTOM.z;
	vec3 origin = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 at = (VIEW_MATRIX * vec4(origin, 1.0)).xyz;
	// In front of the body, and never larger than a part of the screen.
	at *= 1.0 - min(0.7 / max(length(at), 1.0), 0.3);
	size = min(size * 0.95, -at.z * 0.2);
	vec2 corner = turned(look.g) * VERTEX.xy * size;
	if (age < 0.0 || age >= 1.0) {
		at = vec3(0.0, 0.0, 1000.0);
	}
	MODELVIEW_MATRIX = mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(at, 1.0));
	VERTEX = vec3(corner, 0.0);
}

// Sparks that fly out of the middle: a few thin streaks, each with a way, a length and a
// pace of its own.
float sparks(vec2 p) {
	float heat = 0.0;
	for (int n = 0; n < 9; n++) {
		float own = paint_hash(vec2(float(n), seed));
		float other = paint_hash(vec2(seed, float(n) + 3.0));
		vec2 q = turned(-TAU * (float(n) + own) / 9.0) * p;
		float front = (0.25 + 0.75 * other) * (1.0 - pow(1.0 - age, 2.5));
		float behind = (front - q.x) / (0.34 * (1.0 - age) + 0.02);
		float line = (1.0 - abs(q.y) / 0.018) * step(0.0, behind) * step(behind, 1.0) * smoothstep(0.10, 0.24, q.x);
		heat = max(heat, line * (1.0 - behind * 0.7));
	}
	return heat * (1.0 - age * age);
}

vec4 draw_gas(vec2 uv, int school, float from) {
	vec4 seen = sprite(BLAST, uv, mix(from, 1.0, age * 0.8));
	vec3 glow = mix(deeps[school], mix(mids[school], cores[school], smoothstep(0.6, 1.0, seen.r)), smoothstep(0.2, 0.7, seen.r));
	return sprite_gas(seen, glow, mix(vec3(0.16), deeps[school], 0.35)) * (1.0 - age * age);
}

vec4 draw_splash(vec2 uv, int school) {
	vec4 seen = sprite(SPLASH, uv, 0.18 + age * 0.82);
	vec3 tone = mix(inks[school], deeps[school], seen.r) + mids[school] * seen.g * 0.5;
	return vec4(tone, 1.0) * step(0.4, seen.a) * 0.95;
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	vec2 uv = sprite_mirror(UV, seed);
	int school = int(look.r + 0.5);
	vec4 done;
	if (school == 3) {
		done = draw_gas(uv, school, 0.1);
	} else if (school == 9 || school == 11) {
		done = draw_splash(uv, school);
	} else if (school == 2 || school == 6 || school == 7) {
		// The dead, the Void and souls leave a breath of dark smoke.
		done = draw_gas(uv, school, 0.45);
	} else {
		float heat = sparks(p);
		done = vec4(mix(mids[school], cores[school] * 1.2, smoothstep(0.3, 0.8, heat)), 1.0) * smoothstep(0.05, 0.3, heat);
	}
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
