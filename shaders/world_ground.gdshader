// The ground of the worlds below the forest: flat painted shapes in two tones,
// pools of light with hard edges, paths laid with flat stones, bare rock where
// it is steep, and cracks that shine. Used by WorldGround. The colours come
// from a WorldMood.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/forest_light.gdshaderinc"

// Red is path, green is worn ground around a place, blue is shining cracks.
uniform sampler2D paths : filter_linear, repeat_disable;
uniform float map_size = 240.0;
uniform vec3 ground_color : source_color = vec3(0.20, 0.22, 0.26);
uniform vec3 patch_color : source_color = vec3(0.25, 0.28, 0.31);
uniform vec3 pool_color : source_color = vec3(0.36, 0.42, 0.44);
uniform float pool_share : hint_range(0.0, 1.0) = 0.25;
uniform vec3 path_color : source_color = vec3(0.38, 0.35, 0.32);
uniform vec3 worn_color : source_color = vec3(0.32, 0.27, 0.24);
uniform vec3 steep_color : source_color = vec3(0.13, 0.13, 0.17);
uniform vec3 vein_color : source_color = vec3(0.4, 0.9, 1.0);
uniform float vein_shine = 1.5;
uniform float paving : hint_range(0.0, 1.0) = 0.6;

varying vec3 place;
varying vec3 up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
}

// Flat stones. x is how far inside a stone this is, below 0 between them, and
// y is a number of its own for each stone.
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
	vec3 worn = texture(paths, at / map_size + 0.5).rgb;
	float fine = flat_noise(at * 1.3);
	float ragged = (fine - 0.5) * 0.36 + (flat_noise(at * 0.35 + 7.0) - 0.5) * 0.30;

	vec3 color = mix(ground_color, patch_color, flat_step(0.52, flat_noise(at * 0.11) + ragged * 0.5));
	color = mix(color, ground_color * 0.82, 0.7 * flat_step(0.66, flat_noise(at * 0.23 + 40.0) + ragged * 0.4));
	color = mix(color, worn_color, flat_step(0.5, worn.g + ragged));

	float is_path = flat_step(0.5, worn.r + ragged * 0.8);
	vec2 stone = get_stone(at * 0.62);
	float laid = flat_step(0.10, stone.x) * step(1.0 - paving, stone.y * 0.6 + 0.4 * worn.r + 0.1);
	color = mix(color, path_color * 0.80, is_path);
	color = mix(color, path_color * mix(0.92, 1.12, stone.y), is_path * laid);

	float steep = 1.0 - flat_step(0.80, up.y + ragged * 0.10);
	color = mix(color, steep_color * (0.9 + 0.35 * step(0.5, flat_noise(vec2(place.y * 0.9, (at.x + at.y) * 0.12)))), steep);

	// Light that falls through something far above.
	float pool = flat_noise(at * 0.075 + 90.0) + ragged * 0.35;
	color = mix(color, pool_color, 0.75 * flat_step(1.0 - pool_share * 0.62, pool) * (1.0 - steep));

	float vein = worn.b;
	vec2 crack = get_stone(at * 0.42 + ragged * 0.5);
	float shine = (1.0 - flat_step(0.055, crack.x)) * flat_step(0.35, vein + ragged * 0.5);
	ALBEDO = mix(color, vein_color, shine);
	EMISSION = color * 0.05 + vein_color * shine * vein_shine * (0.75 + 0.25 * sin(TIME * 1.4 + stone.y * 6.0));
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5 + ragged;
}
