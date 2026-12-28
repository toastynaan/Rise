// The ground of the Eternal Crypt: bare dark earth in two tones, ways laid with
// straight slabs of stone in rows, a border and inlays along the avenue, and
// warm steps of light around candles. Takes the same colours and the same map
// as world_ground.gdshader.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/forest_light.gdshaderinc"

// Red is path, green is candle light, blue is cracks with fire in them.
uniform sampler2D paths : filter_linear, repeat_disable;
uniform float map_size = 240.0;
uniform vec3 ground_color : source_color = vec3(0.20, 0.22, 0.26);
uniform vec3 patch_color : source_color = vec3(0.25, 0.28, 0.31);
uniform vec3 pool_color : source_color = vec3(0.36, 0.42, 0.44);
uniform float pool_share : hint_range(0.0, 1.0) = 0.25;
uniform vec3 path_color : source_color = vec3(0.38, 0.35, 0.32);
uniform vec3 worn_color : source_color = vec3(0.32, 0.27, 0.24);
uniform vec3 steep_color : source_color = vec3(0.13, 0.13, 0.17);
uniform vec3 vein_color : source_color = vec3(1.0, 0.42, 0.13);
uniform float vein_shine = 1.5;
uniform float paving : hint_range(0.0, 1.0) = 0.8;
// Half the width of the avenue along x = 0. 0 draws no border.
uniform float avenue_half = 4.9;

varying vec3 place;
varying vec3 up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
}

// Slabs in rows across z. x is how far inside a slab this is, in meters, and y
// is a number of its own for each slab.
vec2 get_slab(vec2 at) {
	const float depth = 1.7;
	float row = floor(at.y / depth);
	float wide = mix(2.0, 3.2, flat_hash(vec2(row, 4.0)));
	float along = at.x / wide + flat_hash(vec2(row, 9.0));
	float own = floor(along);
	vec2 inside = (0.5 - abs(vec2(fract(along), fract(at.y / depth)) - 0.5)) * vec2(wide, depth);
	return vec2(min(inside.x, inside.y), flat_hash(vec2(own, row) + 3.7));
}

vec2 get_cell(vec2 p) {
	vec2 cell = floor(p);
	float first = 8.0;
	float second = 8.0;
	vec2 mine = cell;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 other = cell + vec2(float(x), float(y));
			float gap = length(other + vec2(flat_hash(other), flat_hash(other + 31.7)) - p);
			if (gap < first) {
				second = first;
				first = gap;
				mine = other;
			} else if (gap < second) {
				second = gap;
			}
		}
	}
	return vec2(second - first, flat_hash(mine + 5.3));
}

void fragment() {
	vec2 at = place.xz;
	vec3 map = texture(paths, at / map_size + 0.5).rgb;
	float ragged = (flat_noise(at * 1.3) - 0.5) * 0.30 + (flat_noise(at * 0.35 + 7.0) - 0.5) * 0.30;

	vec3 color = mix(ground_color, patch_color, flat_step(0.52, flat_noise(at * 0.11) + ragged * 0.5));
	color = mix(color, ground_color * 0.78, 0.7 * flat_step(0.66, flat_noise(at * 0.23 + 40.0) + ragged * 0.4));

	// A slab lies there as a whole, or it is gone as a whole.
	vec2 slab = get_slab(at);
	float laid = flat_step(0.42 + 0.34 * slab.y * (1.2 - paving), map.r + (slab.y - 0.5) * 0.22);
	float inside = flat_step(0.045, slab.x);
	float worn_edge = flat_step(0.045 + 0.16 * step(0.80, slab.y) * flat_noise(at * 2.1), slab.x);
	vec3 stone = path_color * mix(0.84, 1.14, floor(slab.y * 4.0) / 3.0);
	// Where the way runs out, its bed of dust still shows.
	color = mix(color, path_color * 0.52, flat_step(0.34, map.r + ragged * 0.5));
	color = mix(color, stone, laid * inside * worn_edge);

	float side = abs(at.x);
	if (avenue_half > 0.0 && side < avenue_half) {
		float edge = step(avenue_half - 0.75, side) * step(side, avenue_half - 0.15);
		float block = step(0.06, abs(fract(at.y / 2.4) - 0.5) * -2.4 + 1.2);
		color = mix(color, path_color * 1.32, edge * block * step(0.6, map.r));
		// Dark diamonds down the middle, some of them worn away.
		float bay = floor(at.y / 9.0);
		vec2 out_of = vec2(side, abs(fract(at.y / 9.0) - 0.5) * 9.0);
		float diamond = out_of.x + out_of.y * 0.62;
		float keeps = step(0.25, flat_hash(vec2(bay, 2.0))) * step(0.6, map.r);
		color = mix(color, path_color * 0.60, (1.0 - flat_step(1.9, diamond)) * keeps * inside);
		color = mix(color, path_color * 1.32, (1.0 - flat_step(0.8, diamond)) * keeps);
	}

	float steep = 1.0 - flat_step(0.80, up.y + ragged * 0.10);
	color = mix(color, steep_color * (0.9 + 0.35 * step(0.5, flat_noise(vec2(place.y * 0.9, (at.x + at.y) * 0.12)))), steep);

	// Pale light that falls through the vault.
	float pool = flat_noise(at * 0.075 + 90.0) + ragged * 0.30;
	float pale = flat_step(1.0 - pool_share * 0.62, pool) * (1.0 - steep);
	color = mix(color, color * 1.35 + pool_color * 0.22, 0.85 * pale);

	// Candle light in two steps. What lies there can still be seen.
	float warm = map.g + ragged * 0.35;
	float near = flat_step(0.30, warm) * 0.45 + flat_step(0.72, warm) * 0.55;
	color = mix(color, color * vec3(1.55, 1.20, 0.80) + worn_color * 0.42, near);

	vec2 crack = get_cell(at * 0.30 + ragged * 0.5);
	float shine = (1.0 - flat_step(0.075 * map.b, crack.x)) * step(0.25, map.b);
	ALBEDO = mix(color, vein_color, shine);
	EMISSION = color * 0.05 + vein_color * shine * vein_shine * (0.8 + 0.2 * sin(TIME * 1.4 + at.x)) + vein_color * color * (1.0 - smoothstep(0.0, 0.5, crack.x)) * map.b * 0.9;
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5 + ragged;
}
