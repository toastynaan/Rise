// Dungeon stone: brick walls and flagstone floors, drawn from noise, so no
// textures are needed.
//
// The pattern follows the world, so neighbouring boxes line up. A piece
// that can move (a wall chunk) sets `follow_mesh` and its place in the wall
// as `chunk_offset`, and carries its bricks with it.
shader_type spatial;

uniform vec3 stone_color : source_color = vec3(0.30, 0.30, 0.34);
uniform vec3 mortar_color : source_color = vec3(0.07, 0.07, 0.08);
uniform vec3 stain_color : source_color = vec3(0.13, 0.17, 0.11);
// Width and height of one brick on walls, and one slab on floors, in meters.
uniform vec2 brick_size = vec2(1.0, 0.5);
uniform vec2 slab_size = vec2(1.5, 1.5);
uniform float gap = 0.022;
uniform float stain = 0.5;
// Dark cracks, for walls that can be broken.
uniform float cracks = 0.0;
uniform bool follow_mesh = false;
instance uniform vec3 chunk_offset = vec3(0.0);

varying vec3 place;
varying vec3 facing;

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
	if (follow_mesh) {
		place = VERTEX + chunk_offset;
		facing = NORMAL;
	} else {
		place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	}
}

void fragment() {
	vec3 side = abs(facing);
	bool is_floor = side.y > 0.7;
	vec2 at = place.xy;
	vec3 along = vec3(1.0, 0.0, 0.0);
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec2 size = brick_size;
	if (is_floor) {
		at = place.xz;
		up = vec3(0.0, 0.0, 1.0);
		size = slab_size;
	} else if (side.x > side.z) {
		at = place.zy;
		along = vec3(0.0, 0.0, 1.0);
	}

	vec2 grid = at / size;
	// Every second row is shifted, as bricks are laid.
	grid.x += 0.5 * mod(floor(grid.y), 2.0);
	vec2 brick = floor(grid);
	vec2 inside = (fract(grid) - 0.5) * size;
	vec2 to_edge = size * 0.5 - abs(inside);
	float edge = min(to_edge.x, to_edge.y) + (noise(at * 9.0) - 0.5) * 0.03;
	float is_stone = smoothstep(gap * 0.5, gap * 1.6, edge);

	float grain = noise(at * 14.0) * 0.5 + noise(at * 37.0) * 0.3 + noise(at * 3.1) * 0.2;
	float shade = 0.72 + 0.42 * hash(brick + 7.0);
	vec3 color = stone_color * shade * (0.68 + 0.6 * grain);
	color = mix(mortar_color, color, is_stone);

	// Damp patches: low on walls, in wide spots on floors.
	float low = is_floor ? 0.55 : 1.0 - smoothstep(0.0, 2.2, place.y);
	float damp = smoothstep(0.42, 0.72, noise(at * 0.45) * 0.7 + noise(at * 2.3) * 0.3) * low * stain;
	color = mix(color, stain_color * (0.5 + 0.7 * grain), damp * 0.75);

	float line = abs(noise(at * 1.1 + 40.0) + 0.35 * noise(at * 4.0) - 0.68);
	float crack = (1.0 - smoothstep(0.008, 0.03, line)) * cracks;
	color *= 1.0 - 0.85 * crack;

	// Each stone has a worn, rounded edge.
	vec2 slope = vec2(0.0);
	if (to_edge.x < to_edge.y) {
		slope.x = sign(inside.x);
	} else {
		slope.y = sign(inside.y);
	}
	slope *= (1.0 - smoothstep(gap, gap * 3.5, edge)) * 0.75;
	slope += (vec2(noise(at * 14.0 + 3.0), noise(at * 14.0 + 9.0)) - 0.5) * 0.28;
	if (!follow_mesh) {
		vec3 bent = normalize(facing + along * slope.x + up * slope.y);
		NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	}

	ALBEDO = color;
	ROUGHNESS = mix(0.92, 0.45, damp);
	SPECULAR = 0.35;
	AO = mix(0.45, 1.0, is_stone);
}
