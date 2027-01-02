// Rock, laid stone and wood: a few plain faces with a weathered texture. Moss
// lies on top. Used by ForestLook and WorldLook.
//
// Included by rock.gdshader and prop.gdshader. The second defines NEAR_FADE
// first: it is for small things that could stand between the camera and the
// player.
//
// `cracks` above 0 draws the dark cracks that mean "this can break".
// `masonry` above 0 shows the stones a ruin was built of.
#include "res://shaders/forest_light.gdshaderinc"
#include "res://shaders/near_fade.gdshaderinc"

uniform vec3 rock_color : source_color = vec3(0.70, 0.62, 0.49);
uniform vec3 dark_color : source_color = vec3(0.42, 0.38, 0.34);
uniform vec3 moss_color : source_color = vec3(0.40, 0.58, 0.20);
uniform vec3 crack_color : source_color = vec3(0.26, 0.19, 0.15);
uniform float cracks : hint_range(0.0, 1.0) = 0.0;
uniform float moss : hint_range(0.0, 1.0) = 1.0;
uniform float masonry : hint_range(0.0, 1.0) = 0.0;
const vec3 bounce = vec3(0.06, 0.05, 0.035);
// The texture of the stuff it is made of. See psx/surface.gdshaderinc.
uniform int grain_layer = 3;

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
#ifdef NEAR_FADE
	if (!IN_SHADOW_PASS && is_too_near(length(VERTEX), NEAR_FADE, FRAGCOORD.xy)) {
		discard;
	}
#endif
	float tone = clamp(facing.y * 0.34 + 0.56 + 0.16 * (flat_hash(floor(facing.xz * 3.0 + 0.5)) - 0.5), 0.0, 1.0);
	vec3 side = own_facing;
	vec2 wall = own_place.xy;
	if (side.x > side.z && side.x > side.y) {
		wall = own_place.zy;
	} else if (side.y > side.z) {
		wall = own_place.xz;
	}
	vec2 upright = vec2(wall.x, -wall.y);
	vec3 grain = surface(grain_layer, upright);
	vec3 color = mix(dark_color, rock_color, tone);
	// Water stains that run down, and large soft ones.
	float stain = flat_noise(vec2(wall.x * 1.7, wall.y * 0.35)) * 0.5 + flat_noise(wall * 0.45 + 11.0) * 0.5;
	color *= mix(0.74, 1.16, stain);
	float ragged = flat_noise(place.xz * 0.9 + place.y * 0.6) - 0.5;
	if (masonry > 0.0) {
		vec3 brick = surface(BRICK, upright);
		grain = mix(grain, brick * mix(vec3(1.0), grain, 0.35), masonry);
	}
	color *= grain;
	// Moss sits on what looks up, and grows out of the dark places of the stone.
	float green = moss * step(0.62, facing.y + ragged * 0.45 - (grain.g - 1.0) * 0.16);
	green = max(green, moss * masonry * step(0.70, flat_noise(to_texel(wall) * 0.8 + 5.0) - (grain.g - 1.0) * 0.14));
	color = mix(color, moss_color * 0.8 * surface(MOSS, upright), green * 0.92);
	if (cracks > 0.0) {
		vec2 spot = to_texel(wall);
		float gap = net(spot * 0.62 + (flat_noise(spot * 2.4) - 0.5) * 0.34);
		// Whole areas stay free of cracks.
		float here = step(1.0 - cracks * 0.72, flat_noise(wall * 0.5 + 3.0) + 0.3);
		color = mix(color, crack_color * 0.6, (1.0 - step(0.030, gap)) * here);
	}
	ALBEDO = color;
	// Warm light that the sunny ground throws back into the shade.
	EMISSION = color * bounce;
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5 + ragged;
}
