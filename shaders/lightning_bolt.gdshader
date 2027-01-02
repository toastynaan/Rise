// A jagged bolt with forks, drawn along the instance's Y axis. The mesh is a
// flat strip per branch. This shader bends it, turns it to the camera and
// lets it die. Used by LightningBolts.
// VERTEX           x = side of the strip (-1 or 1), y = how far along (0 to 1)
// UV2.x            0 for the bolt itself, 1 and up for its forks
// COLOR            rgb = the colour of the glow, a = share of forks shown
// INSTANCE_CUSTOM  x = when it started, y = how long it lasts, z = seed,
//                  w = width of the glow in meters
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled;

#include "res://schools/lightning/shared/electric.gdshaderinc"

// The clock of LightningBolts, in seconds.
uniform float now = 0.0;

varying float across;
varying float light;
varying vec3 tint;

float hash(float n) {
	return fract(sin(n * 127.13) * 43758.5453);
}

vec2 kick(float n) {
	return vec2(hash(n), hash(n + 41.7)) * 2.0 - 1.0;
}

// Sideways offset at `t`: straight lines between random corners.
vec2 jag(float t, float corners, float seed) {
	float place = t * corners;
	float corner = floor(place);
	return mix(kick(corner + seed), kick(corner + 1.0 + seed), place - corner);
}

// The same with soft corners.
vec2 sway(float t, float corners, float seed) {
	float place = t * corners;
	float corner = floor(place);
	return mix(kick(corner + seed), kick(corner + 1.0 + seed), smoothstep(0.0, 1.0, place - corner));
}

// One long sweep with finer and finer kinks in it. The sweep stays where it is, and
// the finest kinks jump with every beat.
vec3 bolt_path(float t, mat4 at, float size, float seed, float beat) {
	float corners = size < 2.5 ? 2.0 : (size < 8.0 ? 4.0 : 8.0);
	float ends = min(1.0, min(t, 1.0 - t) * 6.0);
	vec2 bend = sway(t, corners, seed) * 0.75;
	bend += jag(t, corners * 2.0, seed + 7.0) * 0.3;
	bend += jag(t, corners * 4.0, seed + 19.0 + floor(beat * 0.5) * 13.0) * 0.19;
	bend += jag(t, corners * 8.0, seed + 31.0 + beat * 17.0) * 0.1;
	bend *= ends * clamp(size * 0.1, 0.05, 0.7);
	return at[3].xyz + at[1].xyz * t + at[0].xyz * bend.x + at[2].xyz * bend.y;
}

void vertex() {
	float age = (now - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.y, 0.001);
	float seed = INSTANCE_CUSTOM.z;
	float branch = UV2.x;
	float t = VERTEX.y;
	float size = length(MODEL_MATRIX[1].xyz);
	float beat = floor((now - INSTANCE_CUSTOM.x) / 0.11);
	float own = hash(seed + branch * 3.7);
	vec3 place;
	vec3 next;
	float width = INSTANCE_CUSTOM.w * 0.8;
	if (branch < 0.5) {
		place = bolt_path(t, MODEL_MATRIX, size, seed, beat);
		next = bolt_path(t + 0.0156, MODEL_MATRIX, size, seed, beat);
		// It swells and thins out along its way, and ends in a point.
		width *= 0.5 + 0.75 * abs(sway(t, 6.0, seed + 50.0).x);
		width *= mix(0.3, 1.0, smoothstep(0.0, 0.12, min(t, 1.0 - t)));
	} else {
		float root = floor((0.12 + 0.72 * hash(seed + branch * 9.1)) * 64.0) / 64.0;
		vec2 way = normalize(kick(seed + branch * 5.3) + vec2(0.001));
		float reach = min(size * (0.12 + 0.26 * own), 3.4);
		vec3 lean = normalize(MODEL_MATRIX[1].xyz / size * 1.2 + (MODEL_MATRIX[0].xyz * way.x + MODEL_MATRIX[2].xyz * way.y));
		vec3 from = bolt_path(root, MODEL_MATRIX, size, seed, beat);
		float other = seed + branch * 17.0 + beat;
		vec2 bend = (sway(t, 2.0, other) * 0.16 + jag(t, 4.0, other + 5.0) * 0.07 + jag(t, 16.0, other + 9.0) * 0.03) * reach;
		vec2 bend_next = (sway(t + 0.05, 2.0, other) * 0.16 + jag(t + 0.05, 4.0, other + 5.0) * 0.07 + jag(t + 0.05, 16.0, other + 9.0) * 0.03) * reach;
		float free = min(1.0, t * 4.0);
		place = from + lean * reach * t + (MODEL_MATRIX[0].xyz * bend.x + MODEL_MATRIX[2].xyz * bend.y) * free;
		next = from + lean * reach * (t + 0.05) + (MODEL_MATRIX[0].xyz * bend_next.x + MODEL_MATRIX[2].xyz * bend_next.y) * free;
		width *= 0.42 * (1.0 - t * 0.85);
	}
	vec3 eye = CAMERA_POSITION_WORLD - place;
	float away = length(eye);
	// Far bolts keep a width that can still be seen. Near ones never fill
	// the screen.
	width = clamp(width, away * (branch < 0.5 ? 0.0085 : 0.0085 * (1.0 - t * 0.6)), away * 0.04);
	vec3 side = normalize(cross(next - place, eye) + vec3(0.00001));
	place += side * VERTEX.x * width;
	// A bolt with a long life is a thread: it stays, then goes out.
	float left = clamp(1.0 - age, 0.0, 1.0);
	light = INSTANCE_CUSTOM.y > 0.4 ? smoothstep(0.0, 0.25, left) * 0.55 : left * (1.6 - 0.6 * left);
	light *= mix(0.8, 1.0, hash(beat + seed));
	light *= smoothstep(1.2, 3.5, away);
	across = VERTEX.x;
	tint = COLOR.rgb;
	if (age < 0.0 || age >= 1.0 || (branch > 0.5 && own > COLOR.a)) {
		place = vec3(0.0, -1000.0, 0.0);
	}
	VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec4 done = electric_line(abs(across), light, tint);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
