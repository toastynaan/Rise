// The ground of the Astral Sanctum: dusky star moss in flat painted shapes,
// pools of moonlight with hard edges, and what is left of a floor of marble,
// laid in large slabs with gold between them. Used by AstralGround.
//
// The map: red is a way of slabs, green is a square with a pattern of two
// stones, blue is starlight in cracks. A slab is there or gone as a whole, so
// that the edge of every floor looks broken.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/forest_light.gdshaderinc"

uniform sampler2D paths : filter_linear, repeat_disable;
uniform float map_size = 240.0;
uniform vec3 ground_color : source_color = vec3(0.24, 0.22, 0.36);
uniform vec3 patch_color : source_color = vec3(0.29, 0.27, 0.43);
uniform vec3 pool_color : source_color = vec3(0.42, 0.41, 0.58);
uniform float pool_share : hint_range(0.0, 1.0) = 0.3;
uniform vec3 path_color : source_color = vec3(0.58, 0.54, 0.60);
uniform vec3 worn_color : source_color = vec3(0.36, 0.33, 0.50);
uniform vec3 steep_color : source_color = vec3(0.20, 0.17, 0.32);
uniform vec3 vein_color : source_color = vec3(0.4, 0.88, 1.0);
uniform vec3 gold_color : source_color = vec3(0.78, 0.55, 0.26);
uniform float vein_shine = 0.9;
// The size of a slab, in meters.
const vec2 SLAB = vec2(2.6, 1.7);
const float TILE = 2.2;

varying vec3 place;
varying vec3 up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
}

// How far inside a stone, and a number of its own. For the cracks.
vec2 get_stone(vec2 at) {
	vec2 cell = floor(at);
	float first = 8.0;
	float second = 8.0;
	vec2 own = cell;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 other = cell + vec2(float(x), float(y));
			float gap = length(other + 0.15 + 0.7 * vec2(flat_hash(other), flat_hash(other + 31.7)) - at);
			if (gap < first) {
				second = first;
				first = gap;
				own = other;
			} else if (gap < second) {
				second = gap;
			}
		}
	}
	return vec2(second - first, flat_hash(own + 5.3));
}

void fragment() {
	vec2 at = place.xz;
	float pixel = max(fwidth(at.x), fwidth(at.y)) + 0.0001;
	vec3 worn = texture(paths, at / map_size + 0.5).rgb;
	float fine = flat_noise(at * 1.3);
	float ragged = (fine - 0.5) * 0.36 + (flat_noise(at * 0.35 + 7.0) - 0.5) * 0.30;

	vec3 color = mix(ground_color, patch_color, flat_step(0.50, flat_noise(at * 0.13) + ragged * 0.6));
	color = mix(color, ground_color * 0.80, 0.75 * flat_step(0.64, flat_noise(at * 0.21 + 40.0) + ragged * 0.5));
	float pool = flat_noise(at * 0.085 + 90.0) + ragged * 0.35;
	color = mix(color, pool_color, 0.75 * flat_step(1.0 - pool_share * 0.62, pool));

	// The way: slabs, each second row shifted.
	vec2 grid = at / SLAB;
	grid.x += 0.5 * mod(floor(grid.y), 2.0);
	vec2 slab = floor(grid);
	vec2 middle = (slab + 0.5 - vec2(0.5 * mod(slab.y, 2.0), 0.0)) * SLAB;
	float own = flat_hash(slab + 3.0);
	float here = texture(paths, middle / map_size + 0.5).r;
	vec2 inside = (0.5 - abs(fract(grid) - 0.5)) * SLAB;
	float border = min(inside.x, inside.y) - 0.05 * fine;
	float laid = step(0.30 + 0.45 * own, here);
	color = mix(color, color * 0.72, laid * (1.0 - smoothstep(0.0, pixel, border)));
	vec3 stone = path_color * mix(0.84, 1.10, flat_hash(slab + 9.0));
	stone = mix(stone, stone * 0.84, flat_step(0.60, flat_noise(at * 0.9 + own * 30.0)));
	color = mix(color, stone, laid * smoothstep(0.06, 0.06 + pixel, border));
	color = mix(color, gold_color, laid * step(0.80, own) * (smoothstep(0.17, 0.17 + pixel, border) - smoothstep(0.24, 0.24 + pixel, border)));

	// The square: diamonds of two stones, with a gold star where they meet.
	vec2 turned = vec2(at.x + at.y, at.x - at.y) * 0.70711 / TILE;
	vec2 tile = floor(turned);
	vec2 tile_middle = (tile + 0.5) * TILE;
	vec2 tile_place = vec2(tile_middle.x + tile_middle.y, tile_middle.x - tile_middle.y) * 0.70711;
	float square = texture(paths, tile_place / map_size + 0.5).g;
	float tile_own = flat_hash(tile + 21.0);
	float is_square = step(0.32 + 0.40 * tile_own, square);
	vec2 in_tile = (0.5 - abs(fract(turned) - 0.5)) * TILE;
	float tile_border = min(in_tile.x, in_tile.y);
	vec3 marble = mix(path_color * 1.04, worn_color, mod(tile.x + tile.y, 2.0));
	marble *= mix(0.92, 1.06, tile_own);
	color = mix(color, marble * 0.66, is_square);
	color = mix(color, marble, is_square * smoothstep(0.03, 0.03 + pixel, tile_border));
	vec2 corner = abs(fract(turned + 0.5) - 0.5) * TILE;
	float star = 0.20 - (corner.x + corner.y) * 0.5 - sqrt(corner.x * corner.y + 0.0001) * 0.75;
	color = mix(color, gold_color, is_square * smoothstep(0.0, pixel, star));

	float steep = 1.0 - flat_step(0.80, up.y + ragged * 0.10);
	color = mix(color, steep_color, steep * (1.0 - max(is_square, laid)));

	vec2 crack = get_stone(at * 0.42 + ragged * 0.5);
	float shine = (1.0 - flat_step(0.050, crack.x)) * flat_step(0.42, worn.b + ragged * 0.6);
	ALBEDO = mix(color, vein_color, shine);
	EMISSION = color * 0.05 + vein_color * shine * vein_shine * (0.72 + 0.28 * sin(TIME * 1.4 + at.x * 0.3));
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5 + ragged;
}
