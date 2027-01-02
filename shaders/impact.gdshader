// What a hit looks like on the body it lands on. Each school has a shape of
// its own, painted on a card that turns to the camera. Used by ImpactFx.
// COLOR            r = the school, g = its angle on the screen in radians,
//                  b = 1 for a kill, which is larger and stays longer
// INSTANCE_CUSTOM  x = when it started, y = how long it lasts, z = seed
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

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
	size = min(size * 0.62, -at.z * 0.2);
	vec2 corner = turned(look.g) * VERTEX.xy * size;
	if (age < 0.0 || age >= 1.0) {
		at = vec3(0.0, 0.0, 1000.0);
	}
	MODELVIEW_MATRIX = mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(at, 1.0));
	VERTEX = vec3(corner, 0.0);
}

// Rays from the middle. Every one has a length of its own.
float rays(vec2 p, float count, float from, float to, float width) {
	float lane = (atan(p.y, p.x) / TAU + 0.5) * count;
	float own = paint_hash(vec2(floor(lane), seed));
	float r = length(p);
	float reach = mix(from, to, 0.45 + 0.55 * own);
	float along = clamp((r - from) / max(reach - from, 0.01), 0.0, 1.0);
	float room = width * sin(along * PI) + 0.001;
	float aside = abs(fract(lane) - 0.5) * TAU / count * r;
	return clamp(1.0 - aside / room, 0.0, 1.0) * step(from, r) * step(r, reach);
}

float steel(vec2 p, float grow) {
	float thin = 1.0 - age;
	float cut = stroke(p, 0.98 * grow, 0.13 * thin + 0.01);
	float glint = stroke(turned(1.25) * p, 0.5 * grow, 0.09 * thin * thin + 0.005);
	return max(cut * 1.3, glint * 1.1);
}

float push(vec2 p, float grow) {
	// One bent plate of air that is driven along p.x, the way of the blow, and
	// a short burst of chips behind it.
	float r = length(p);
	float a = abs(atan(p.y, p.x));
	float left = 1.0 - age;
	float near = sqrt(max(1.0 - a / 1.0, 0.0));
	float inward = (0.88 * grow - r) / (0.34 * left * near + 0.001);
	float plate = min(inward * 6.0, 1.15 - inward) * step(a, 1.0) * step(0.0, inward);
	return max(plate * 1.1, rays(p, 6.0, 0.05, 0.5 * grow, 0.1 * left));
}

float claws(vec2 p, float grow) {
	float heat = 0.0;
	for (int n = -1; n <= 1; n++) {
		vec2 q = p - vec2(float(n) * 0.12, float(n) * 0.36);
		q.y += q.x * q.x * 0.45;
		float reach = (0.85 - 0.18 * abs(float(n))) * grow;
		heat = max(heat, stroke(q, reach, 0.11 * (1.0 - age * 0.8)) * (1.15 - 0.1 * abs(float(n))));
	}
	// Thin and dark: it is mostly ink, with a green line in it.
	return heat * 0.8;
}

float blaze(vec2 p, float grow) {
	p.y += age * 0.22;
	float r = length(p);
	float a = atan(p.y, p.x);
	float tongue = paint_noise(vec2(a * 2.6 + seed * 7.0, r * 2.2 - age * 3.0 + seed));
	float room = grow * (0.42 + 0.62 * tongue);
	return (1.0 - r / room) * 1.5 - age * age * (0.5 + paint_noise(p * 5.0 + seed) * 1.4);
}

float crystal(vec2 p, float grow) {
	float sector = TAU / 6.0;
	float a = mod(atan(p.y, p.x) + sector * 0.5, sector) - sector * 0.5;
	vec2 q = length(p) * vec2(cos(a), abs(sin(a)));
	float own = mod(floor((atan(p.y, p.x) / TAU + 0.5) * 6.0 + 0.5), 2.0);
	float reach = grow * mix(0.95, 0.62, own);
	float arm = 1.0 - q.x / reach - q.y / 0.13;
	vec2 twig = turned(-1.0) * (q - vec2(reach * 0.5, 0.0));
	float side = 1.0 - abs(twig.x) / (reach * 0.3) - abs(twig.y) / 0.05;
	// One half of each arm is in shade, like a cut stone.
	float facet = mod(atan(p.y, p.x) + sector * 0.5, sector) > sector * 0.5 ? 0.0 : 0.22;
	return max(arm * 1.7 - facet, side) - age * age * 0.9;
}

float spark(vec2 p, float grow) {
	float beat = floor(age * 5.0);
	float r = length(p);
	float heat = 0.0;
	for (int n = 0; n < 5; n++) {
		float way = TAU * (float(n) + paint_hash(vec2(float(n), seed + beat)) * 0.8) / 5.0;
		vec2 q = turned(-way) * p;
		float bend = (paint_noise(vec2(q.x * 7.0 + seed * 9.0, float(n) * 3.0 + beat)) - 0.5) * 0.42 * smoothstep(0.0, 0.3, q.x);
		float reach = grow * (0.55 + 0.45 * paint_hash(vec2(seed, float(n) + beat)));
		float room = 0.1 * (1.0 - q.x / reach) + 0.012;
		heat = max(heat, (1.0 - abs(q.y - bend) / room) * step(0.0, q.x) * step(q.x, reach));
	}
	return max(heat, 1.0 - r / (0.24 * (1.0 - age))) * 1.15;
}

float swirl(vec2 p, float grow, float arms, float twist, float width) {
	float r = length(p);
	float lane = fract((atan(p.y, p.x) / TAU) * arms + r * twist - age * 1.2 + seed);
	float room = width * sin(clamp(r / grow, 0.0, 1.0) * PI);
	return (1.0 - abs(lane - 0.5) / max(room, 0.001)) * step(r, grow);
}

// One stroke of a brush that goes round, thick where it starts and dry where it
// ends, with the print of the palm in the middle.
float brush_circle(vec2 p, float grow) {
	float r = length(p);
	float along = fract(atan(p.y, p.x) / TAU + seed);
	float drawn = clamp(age * 4.0 + 0.3, 0.0, 0.68);
	float bristle = paint_noise(vec2(r * 26.0, along * 5.0 + seed * 9.0));
	float room = (0.27 - 0.3 * along) * (1.0 - age * 0.75);
	float circle = 1.25 - abs(r - 0.74 * grow) / max(room, 0.001) - bristle * along * 1.7;
	float print = 1.25 - r / (0.3 * max(1.0 - age * 1.8, 0.0) + 0.004);
	return max(circle * step(along, drawn), print);
}

// Tongues of blood, each with a width, a length and a bend of its own, and a drop
// that has torn off the end of it.
float splash(vec2 p, float grow) {
	p.y += age * age * 0.35;
	float left = 1.0 - age * 0.75;
	float around = paint_noise(normalize(p + vec2(0.001)) * 2.0 + seed * 9.0);
	float heat = 1.25 - length(p) / (0.36 * left * (0.55 + 0.7 * around));
	for (int n = 0; n < 7; n++) {
		float own = paint_hash(vec2(float(n), seed));
		float other = paint_hash(vec2(seed, float(n) + 3.0));
		vec2 q = turned(-TAU * (float(n) + own) / 7.0) * p;
		q.y -= (other - 0.5) * 1.1 * q.x * q.x;
		float reach = grow * (0.32 + 0.6 * other * other);
		float along = clamp(q.x / reach, 0.0, 1.0);
		float room = (0.05 + 0.08 * own) * (1.0 - along) * left + 0.001;
		heat = max(heat, (1.2 - abs(q.y) / room) * step(0.0, q.x) * step(q.x, reach));
		vec2 torn = vec2((q.x - reach * (1.05 + 0.25 * age)) * 0.5, q.y);
		heat = max(heat, 1.1 - length(torn) / ((0.025 + 0.035 * own) * left));
	}
	return heat * 0.85;
}

// Water: a round splash that opens in the middle, and round drops that fly out of it.
float drops(vec2 p, float grow) {
	p.y += age * age * 0.3;
	float left = 1.0 - age * 0.8;
	float r = length(p);
	float wobble = paint_noise(normalize(p + vec2(0.001)) * 2.4 + seed * 9.0);
	float heat = 1.3 - r / (0.36 * grow * left * (0.6 + 0.7 * wobble));
	heat -= 1.6 * smoothstep(0.25, 0.7, age) * (1.0 - smoothstep(0.0, 0.34, r));
	for (int n = 0; n < 8; n++) {
		float own = paint_hash(vec2(float(n), seed));
		float other = paint_hash(vec2(seed, float(n) + 3.0));
		vec2 q = turned(-TAU * (float(n) + own) / 8.0) * p;
		float out_at = grow * (0.42 + 0.48 * other);
		heat = max(heat, 1.25 - length(vec2((q.x - out_at) * 0.75, q.y)) / ((0.035 + 0.055 * own) * left + 0.001));
	}
	return heat * 0.85;
}

float seal(vec2 p, float grow) {
	vec2 q = abs(p);
	float hex = max(q.x * 0.866 + q.y * 0.5, q.y);
	float rim = 1.0 - abs(hex - 0.7 * grow) / (0.12 * (1.0 - age) + 0.012);
	// The rim breaks open at its corners. A long glint stands in the middle and
	// does not touch it, or the seal looks like a wheel.
	float corner = abs(fract((atan(p.y, p.x) / TAU + 0.5) * 6.0) - 0.5) * 2.0;
	rim -= smoothstep(0.75 - age * 0.9, 0.85 - age * 0.9, 1.0 - corner);
	float glint = max(stroke(p.yx, 0.5 * grow, 0.17 * (1.0 - age)), stroke(p, 0.3 * grow, 0.13 * (1.0 - age)));
	return max(rim, glint * 1.3);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	int school = int(look.r + 0.5);
	float grow = 1.0 - pow(1.0 - min(age * 1.5 + 0.35, 1.0), 3.0);
	float heat = 0.0;
	if (school == 0) { heat = steel(p, grow); }
	else if (school == 1) { heat = push(p, grow); }
	else if (school == 2) { heat = claws(p, grow); }
	else if (school == 3) { heat = blaze(p, grow); }
	else if (school == 4) { heat = crystal(p, grow); }
	else if (school == 5) { heat = spark(p, grow); }
	else if (school == 6) { heat = swirl(p, 1.0 - age * 0.75, 4.0, 0.9, 0.42); }
	else if (school == 7) { heat = swirl(p, grow, 2.0, -0.75, 0.3); }
	else if (school == 8) { heat = brush_circle(p, grow); }
	else if (school == 9) { heat = splash(p, grow); }
	else if (school == 11) { heat = drops(p, grow); }
	else { heat = seal(p, grow); }
	heat -= smoothstep(0.45, 1.0, age) * (0.3 + 0.8 * paint_noise(p * 4.0 + seed * 9.0));
	vec4 done = paint(heat, inks[school], deeps[school], mids[school], cores[school]);
	if (school == 6) {
		// The Void leaves a hole. Its light is only on the rim.
		float hole = hard(length(p), 0.36 * (1.0 - age));
		done = mix(done, vec4(inks[6] * 0.6, 1.0), hole);
	}
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
