// The forest floor: a meadow, trodden paths with flat stones in them,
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
	// Everything is worked out for the middle of a texture pixel, so that every
	// border has the same pixels as the textures. The lighter pixels of a
	// texture reach further over a border than the dark ones.
	vec2 spot = to_texel(at);
	vec3 worn = texture(paths, spot / map_size + 0.5).rgb;
	float ragged = get_ragged(spot);
	vec3 grass = surface(GRASS, at);
	vec3 dirt = surface(DIRT, at);
	vec3 earth = surface(EARTH, at);
	float tooth = (flat_hash(floor(at * TEXELS)) - 0.5) * 0.10 + (grass.g - 1.0) * 0.10;

	// Two sizes of stains, so that the texture never shows as a grid.
	float stain = flat_noise(at * 0.31) * 0.6 + flat_noise(at * 1.3 + 3.0) * 0.4;
	vec3 color = get_meadow(at) * grass * mix(0.78, 1.16, stain);

	// Bare earth shows through thin grass.
	float thin = flat_noise(spot * 0.42 + 21.0) * 0.6 + flat_noise(spot * 1.9) * 0.4;
	color = mix(color, worn_color * 0.62 * earth, step(0.70, thin + tooth) * 0.85);

	// Steep ground is worn bare in places. A slide line is always worn, with
	// a pale track down its middle that points along it.
	vec3 bare = worn_color * 0.80 * earth * mix(0.85, 1.1, stain);
	float line = step(0.42, worn.b + ragged * 0.3 + tooth);
	color = mix(color, bare, step(BARE, get_bareness(spot, length(up.xz), ragged) + tooth));
	color = mix(color, bare, line);
	color = mix(color, worn_color * 1.02 * dirt, step(0.90, worn.b + ragged * 0.22 + tooth));

	// Paths: a trodden edge, then dirt with stones in it.
	float path = max(worn.r, worn.g * 0.56) + ragged * 0.42 + tooth;
	color = mix(color, mix(meadow_color, path_color, 0.72) * 0.72 * earth, step(0.36, path) * (1.0 - line));
	float sand = step(0.60, path) * (1.0 - line);
	color = mix(color, path_color * 0.86 * dirt * mix(0.84, 1.12, stain), sand);
	if (sand > 0.0 && worn.r > 0.5) {
		vec2 stone = get_stone(spot * 0.95);
		float is_stone = step(0.0, stone.x) * step(0.34, stone.y) * step(0.80, path);
		// A dark rim, as if it was sunk into the ground.
		vec3 slab = stone_color * (0.70 + 0.26 * stone.y) * surface(PLASTER, at + stone.y * 7.0) * mix(0.55, 1.0, step(0.05, stone.x));
		color = mix(color, slab, is_stone * sand);
	}

	// Wet sand along the water.
	float wet = gap - RIVER_HALF_WIDTH + ragged * 2.0;
	color = mix(color, path_color * 0.45 * dirt, 1.0 - step(1.2, wet + tooth * 2.0));

	// The sun comes through gaps in the leaves, in soft patches.
	vec2 slanted = vec2(at.x * 0.86 + at.y * 0.5, at.y * 0.86 - at.x * 0.5) * vec2(0.13, 0.07);
	float spill = flat_noise(slanted) * 0.72 + flat_noise(slanted * 3.7 + 7.0) * 0.28;
	sun_share = mix(shade_share, 1.0, smoothstep(0.24, 0.56, spill + worn.g * 0.1));
	light_wobble = 0.5 + ragged;

	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(up), 0.0)).xyz);
}
