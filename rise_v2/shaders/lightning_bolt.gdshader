// A jagged bolt with forks, drawn along the instance's Y axis. The mesh is a
// flat strip per branch. This shader bends it, turns it to the camera and
// lets it die. Used by LightningBolts.
// VERTEX           x = side of the strip (-1 or 1), y = how far along (0 to 1)
// UV2.x            0 for the bolt itself, 1 and up for its forks
// COLOR            rgb = the colour of the glow, a = share of forks shown
// INSTANCE_CUSTOM  x = when it started, y = how long it lasts, z = seed,
//                  w = width of the glow in meters
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

// The clock of LightningBolts, in seconds.
uniform float now = 0.0;

varying float across;
varying float light;
varying vec3 tint;
varying float hot;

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

vec3 bolt_path(float t, mat4 at, float size, float seed, float beat) {
	float corners = clamp(size * 1.1, 3.0, 9.0);
	float ends = min(1.0, min(t, 1.0 - t) * 7.0);
	vec2 bend = jag(t, corners, seed) * 0.72 + jag(t, corners * 3.0, seed + 7.0 + beat * 13.0) * 0.34;
	bend *= ends * clamp(size * 0.13, 0.07, 0.75);
	return at[3].xyz + at[1].xyz * t + at[0].xyz * bend.x + at[2].xyz * bend.y;
}

void vertex() {
	float age = (now - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.y, 0.001);
	float seed = INSTANCE_CUSTOM.z;
	float branch = UV2.x;
	float t = VERTEX.y;
	float size = length(MODEL_MATRIX[1].xyz);
	float beat = floor((now - INSTANCE_CUSTOM.x) / 0.06);
	float own = hash(seed + branch * 3.7);
	vec3 place;
	vec3 next;
	float width = INSTANCE_CUSTOM.w * 0.5;
	if (branch < 0.5) {
		place = bolt_path(t, MODEL_MATRIX, size, seed, beat);
		next = bolt_path(t + 0.02, MODEL_MATRIX, size, seed, beat);
	} else {
		float root = 0.12 + 0.72 * hash(seed + branch * 9.1);
		vec2 way = normalize(kick(seed + branch * 5.3) + vec2(0.001));
		float reach = min(size * (0.14 + 0.2 * own), 3.2);
		vec3 lean = normalize(MODEL_MATRIX[1].xyz / size * 0.75 + (MODEL_MATRIX[0].xyz * way.x + MODEL_MATRIX[2].xyz * way.y));
		vec3 from = bolt_path(root, MODEL_MATRIX, size, seed, beat);
		vec2 bend = jag(t, 4.0, seed + branch * 17.0 + beat) * reach * 0.16;
		vec2 bend_next = jag(t + 0.05, 4.0, seed + branch * 17.0 + beat) * reach * 0.16;
		float free = min(1.0, t * 4.0);
		place = from + lean * reach * t + (MODEL_MATRIX[0].xyz * bend.x + MODEL_MATRIX[2].xyz * bend.y) * free;
		next = from + lean * reach * (t + 0.05) + (MODEL_MATRIX[0].xyz * bend_next.x + MODEL_MATRIX[2].xyz * bend_next.y) * free;
		width *= 0.55 * (1.0 - t * 0.85);
	}
	vec3 eye = CAMERA_POSITION_WORLD - place;
	float away = length(eye);
	// Far bolts keep a width that can still be seen. Near ones never fill
	// the screen.
	width = clamp(width, away * 0.0035, away * 0.022);
	vec3 side = normalize(cross(next - place, eye) + vec3(0.00001));
	place += side * VERTEX.x * width;
	// A bolt with a long life is a thread: it stays, then goes out.
	float left = clamp(1.0 - age, 0.0, 1.0);
	light = INSTANCE_CUSTOM.y > 0.4 ? smoothstep(0.0, 0.25, left) * 0.55 : left * sqrt(left);
	light *= smoothstep(1.2, 3.5, away);
	hot = light;
	across = VERTEX.x;
	tint = COLOR.rgb;
	if (age < 0.0 || age >= 1.0 || (branch > 0.5 && own > COLOR.a)) {
		place = vec3(0.0, -1000.0, 0.0);
	}
	VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float a = abs(across);
	float core = 1.0 - smoothstep(0.08, 0.24, a);
	float halo = pow(max(1.0 - a, 0.0), 2.4);
	// The core cools to the colour of the glow as it dies.
	vec3 heart = mix(tint, vec3(1.0, 1.0, 0.95), smoothstep(0.25, 0.8, hot));
	ALBEDO = tint * halo * 0.5 + heart * core * 1.25;
	ALPHA = clamp(light, 0.0, 1.0);
}
