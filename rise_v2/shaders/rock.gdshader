// Forest rock: a few clean planes. Each plane has one tone, lighter the more
// it looks up, and moss lies on top as one flat shape. Used by ForestLook.
//
// `cracks` above 0 draws the pale cracks that mean "this can break".
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/forest_light.gdshaderinc"

uniform vec3 rock_color : source_color = vec3(0.25, 0.29, 0.36);
uniform vec3 dark_color : source_color = vec3(0.10, 0.12, 0.17);
uniform vec3 moss_color : source_color = vec3(0.11, 0.25, 0.25);
uniform vec3 crack_color : source_color = vec3(0.47, 0.52, 0.56);
uniform float cracks : hint_range(0.0, 1.0) = 0.0;
uniform float moss : hint_range(0.0, 1.0) = 1.0;

// So that two rocks of the same shape do not have the same cracks.
instance uniform vec3 chunk_offset = vec3(0.0);

varying vec3 place;
varying vec3 own_place;
varying vec3 facing;
varying vec3 own_facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own_place = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)) + chunk_offset;
	own_facing = abs(NORMAL);
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// The distance to the nearest border between the cells of a rough net.
float net(vec2 p) {
	vec2 cell = floor(p);
	float first = 8.0;
	float second = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 other = cell + vec2(float(x), float(y));
			float gap = length(other + vec2(flat_hash(other), flat_hash(other + 31.7)) - p);
			if (gap < first) {
				second = first;
				first = gap;
			} else if (gap < second) {
				second = gap;
			}
		}
	}
	return second - first;
}

void fragment() {
	float tone = clamp(facing.y * 0.55 + 0.35 + 0.22 * (flat_hash(floor(facing.xz * 3.0 + 0.5)) - 0.5), 0.0, 1.0);
	vec3 color = mix(dark_color, rock_color, tone);
	float ragged = flat_noise(place.xz * 0.9 + place.y * 0.6) - 0.5;
	color = mix(color, moss_color, moss * flat_step(0.80, facing.y + ragged * 0.45));
	if (cracks > 0.0) {
		vec3 side = own_facing;
		vec2 wall = own_place.xy;
		if (side.x > side.z && side.x > side.y) {
			wall = own_place.zy;
		} else if (side.y > side.z) {
			wall = own_place.xz;
		}
		float gap = net(wall * 0.62 + (flat_noise(wall * 2.4) - 0.5) * 0.28);
		// Whole areas stay free of cracks.
		float here = step(1.0 - cracks * 0.72, flat_noise(wall * 0.5 + 3.0) + 0.3);
		color = mix(color, crack_color, (1.0 - flat_step(0.034, gap)) * here);
	}
	ALBEDO = color;
	ROUGHNESS = 1.0;
	moon_share = 1.0;
	light_wobble = 0.5 + ragged;
}
