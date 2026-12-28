// The forest floor: a painted meadow, sandy paths with flat stones in them,
// bare earth where it is steep, and sunlight that falls in patches. The river
// is cut out of it. Used by ForestGround.
shader_type spatial;

#include "res://shaders/river_line.gdshaderinc"
#include "res://shaders/forest_light.gdshaderinc"
#include "res://shaders/meadow.gdshaderinc"

// Red is path, green is open ground around a place, blue is a slide line.
uniform sampler2D paths : filter_linear, repeat_disable;
uniform float map_size = 240.0;
uniform vec3 path_color : source_color = vec3(0.80, 0.66, 0.46);
uniform vec3 stone_color : source_color = vec3(0.72, 0.66, 0.56);
// Steep ground. It shows where a slide will be fast.
uniform vec3 worn_color : source_color = vec3(0.76, 0.52, 0.30);
// How dark the shade of far leaves is on the ground.
uniform float shade_share = 0.62;

varying vec3 place;
varying vec3 up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
}

// Flat stones in a path. x is how far inside a stone this is, below 0 between
// them, and y is a number of its own for each stone.
vec2 get_stone(vec2 at) {
	vec2 cell = floor(at);
	float first = 8.0;
	float second = 8.0;
	vec2 own = cell;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 other = cell + vec2(float(x), float(y));
			float gap = length(other + 0.2 + 0.6 * vec2(flat_hash(other), flat_hash(other + 31.7)) - at);
			if (gap < first) {
				second = first;
				first = gap;
				own = other;
			} else if (gap < second) {
				second = gap;
			}
		}
	}
	return vec2(second - first - 0.13, flat_hash(own + 5.3));
}

void fragment() {
	vec2 at = place.xz;
	float gap = river_gap(at);
	if (gap < RIVER_HALF_WIDTH) {
		discard;
	}
	vec3 worn = texture(paths, at / map_size + 0.5).rgb;
	float ragged = get_ragged(at);

	// Soft strokes, as if the grass was dabbed on with a wide brush.
	vec3 color = get_meadow(at);
	float dab = flat_noise(at * vec2(1.7, 1.1)) * 0.6 + flat_noise(at * vec2(4.6, 3.4) + 3.0) * 0.4;
	color *= 0.90 + 0.20 * smoothstep(0.35, 0.65, dab);

	// Steep ground is worn bare in places. A slide line is always worn, with
	// a pale track down its middle that points along it.
	float line = flat_step(0.42, worn.b + ragged * 0.3);
	color = mix(color, worn_color * 0.86, flat_step(BARE, get_bareness(at, length(up.xz), ragged)));
	color = mix(color, worn_color * 0.86, line);
	color = mix(color, worn_color * 1.06, flat_step(0.90, worn.b + ragged * 0.22));

	// Paths: a trodden edge, then sand with stones in it.
	float path = max(worn.r, worn.g * 0.56) + ragged * 0.42;
	color = mix(color, mix(meadow_color, path_color, 0.62) * 0.92, flat_step(0.36, path) * (1.0 - line));
	float sand = flat_step(0.60, path) * (1.0 - line);
	color = mix(color, path_color, sand);
	if (sand > 0.0 && worn.r > 0.5) {
		vec2 stone = get_stone(at * 0.95);
		float is_stone = flat_step(0.0, stone.x) * step(0.34, stone.y) * smoothstep(0.66, 0.92, path);
		color = mix(color, stone_color * (0.86 + 0.22 * stone.y), is_stone * sand);
	}

	// Wet sand along the water.
	float wet = gap - RIVER_HALF_WIDTH + ragged * 2.0;
	color = mix(color, path_color * 0.62, 1.0 - flat_step(1.2, wet));

	// The sun comes through gaps in the leaves.
	vec2 slanted = vec2(at.x * 0.86 + at.y * 0.5, at.y * 0.86 - at.x * 0.5) * vec2(0.13, 0.07);
	float spill = flat_noise(slanted) * 0.72 + flat_noise(slanted * 3.7 + 7.0) * 0.18 + ragged * 0.10;
	sun_share = mix(shade_share, 1.0, smoothstep(0.36, 0.40, spill + worn.g * 0.1));
	light_wobble = 0.5 + ragged;

	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(up), 0.0)).xyz);
}
