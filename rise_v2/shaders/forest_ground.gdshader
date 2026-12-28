// The forest floor: large flat shapes of dark earth and moss, worn paths
// taken from a map, and moonlight that falls in patches. The river is cut
// out of it. Used by ForestGround.
shader_type spatial;

#include "res://shaders/river_line.gdshaderinc"
#include "res://shaders/forest_light.gdshaderinc"

// Red is path, green is open ground around a place, blue is a slide line.
uniform sampler2D paths : filter_linear, repeat_disable;
uniform float map_size = 240.0;
uniform vec3 earth_color : source_color = vec3(0.13, 0.17, 0.22);
uniform vec3 moss_color : source_color = vec3(0.10, 0.23, 0.24);
uniform vec3 path_color : source_color = vec3(0.27, 0.30, 0.36);
// Steep ground. It shows where a slide will be fast.
uniform vec3 worn_color : source_color = vec3(0.36, 0.25, 0.20);

varying vec3 place;
varying vec3 up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
}

void fragment() {
	vec2 at = place.xz;
	float gap = river_gap(at);
	if (gap < RIVER_HALF_WIDTH) {
		discard;
	}
	vec3 worn = texture(paths, at / map_size + 0.5).rgb;
	// One ragged edge for every shape: large waves with small teeth.
	float ragged = (flat_noise(at * 0.55) - 0.5) * 0.7 + (flat_noise(at * 2.3) - 0.5) * 0.3;

	float wide = flat_noise(at * 0.11) + ragged * 0.35;
	vec3 color = mix(earth_color, moss_color, flat_step(0.52, wide));
	color = mix(color, moss_color * 1.35, flat_step(0.78, wide));

	// Steep ground is worn bare in long strips that run down it.
	vec2 down = normalize(up.xz + vec2(0.0001));
	float strip = flat_noise(vec2(dot(at, vec2(-down.y, down.x)) * 0.9, dot(at, down) * 0.10));
	float steep = max(length(up.xz) * 2.6, worn.b * 0.75);
	color = mix(color, worn_color * 0.72, flat_step(0.62, steep + (strip - 0.5) * 0.7));
	color = mix(color, worn_color, flat_step(0.98, steep + (strip - 0.5) * 0.9));

	float path = max(worn.r, worn.g * 0.56) + ragged * 0.42;
	color = mix(color, path_color * 0.78, flat_step(0.40, path) * (1.0 - worn.b * 0.8));
	color = mix(color, path_color, flat_step(0.66, path) * (1.0 - worn.b * 0.8));

	// Wet mud along the water.
	float wet = gap - RIVER_HALF_WIDTH + ragged * 2.0;
	color = mix(color, earth_color * 0.45, 1.0 - flat_step(1.3, wet));

	// The moon comes through gaps in the leaves.
	vec2 slanted = vec2(at.x * 0.86 + at.y * 0.5, at.y * 0.86 - at.x * 0.5) * vec2(0.16, 0.075);
	float spill = flat_noise(slanted) * 0.75 + flat_noise(slanted * 3.1 + 7.0) * 0.25;
	moon_share = mix(0.45, 1.3, flat_step(0.58 - worn.g * 0.06, spill));
	light_wobble = 0.5 + ragged;

	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(up), 0.0)).xyz);
}
