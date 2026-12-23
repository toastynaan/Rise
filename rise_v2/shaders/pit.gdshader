// A hole in the floor, drawn on a flat sheet that lies on it. For every
// pixel the shader follows the view ray down into the hole and paints the
// wall or the bottom it meets, so the hole looks deep from any side.
//
// Per copy:  COLOR rgb = the light at the bottom, INSTANCE_CUSTOM.x = how
// far the hole is open (0 to 1). Used by GravesView and SinkHole.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Half the width and length of the open hole, in meters.
uniform vec2 half_size = vec2(0.42, 0.95);
uniform float depth = 1.3;
// True for a round hole of half_size.x.
uniform bool is_round = false;
uniform vec3 earth : source_color = vec3(0.21, 0.145, 0.105);

varying vec3 rest;
varying vec3 eye;
varying float open;
varying vec3 light;
varying flat float seed;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	rest = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	open = INSTANCE_CUSTOM.x;
	light = COLOR.rgb;
	seed = float(INSTANCE_ID % 13);
}

void fragment() {
	vec2 size = half_size * open;
	vec2 p = rest.xz;
	vec3 ray = normalize(rest - eye);
	float ragged = (noise(p * 5.0 + seed) - 0.5) * 0.22 * min(half_size.x, 1.0);
	float across;
	if (is_round) {
		float angle = atan(p.y, p.x);
		ragged = (noise(vec2(angle * 3.0, seed)) - 0.5) * 0.5 + (noise(vec2(angle * 11.0, seed)) - 0.5) * 0.25;
		across = length(p) - size.x - ragged;
	} else {
		across = max(abs(p.x) - size.x, abs(p.y) - size.y) - ragged;
	}
	if (across > 0.0 || open < 0.02) {
		discard;
	}
	float to_floor = -depth / min(ray.y, -0.001);
	float to_wall;
	if (is_round) {
		vec2 d = ray.xz;
		float a = max(dot(d, d), 0.0001);
		float b = dot(p, d);
		float c = dot(p, p) - pow(size.x + 0.3, 2.0);
		to_wall = (-b + sqrt(max(b * b - a * c, 0.0))) / a;
	} else {
		vec2 edge = size + 0.12;
		vec2 d = ray.xz + vec2(0.00001);
		vec2 t = (sign(d) * edge - p) / d;
		to_wall = min(t.x, t.y);
	}
	float reach = min(to_floor, to_wall);
	vec3 hit = vec3(p.x, 0.0, p.y) + ray * reach;
	float down = clamp(-hit.y / depth, 0.0, 1.0);
	vec3 color;
	if (to_floor < to_wall) {
		float mist = noise(hit.xz * 3.0 + vec2(TIME * 0.25, seed)) * 0.6 + noise(hit.xz * 7.0 - TIME * 0.3) * 0.4;
		color = earth * 0.12 + light * (0.25 + 1.5 * mist * mist);
	} else {
		float layers = noise(vec2((hit.x + hit.z) * 5.0, hit.y * 9.0) + seed);
		color = earth * (0.35 + 0.9 * layers) * (1.0 - down * 0.85);
		color += light * down * down * 0.55;
	}
	// The lip of the hole catches a little light.
	color += earth * 0.5 * smoothstep(-0.07, 0.0, across);
	ALBEDO = color;
}
