// The walls of the old city: pale sandstone blocks, with large flat patches of
// plaster that have not come off yet. Moss climbs up from the ground and lies
// on what is level. `cracks` above 0 draws the dark cracks that mean "this can
// break". Used by KingdomLook.
//
// The rows of blocks run on from piece to piece, because `chunk_offset` says
// how high above the ground a piece begins.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/forest_light.gdshaderinc"

uniform vec3 rock_color : source_color = vec3(0.90, 0.77, 0.57);
uniform vec3 dark_color : source_color = vec3(0.54, 0.45, 0.39);
uniform vec3 plaster_color : source_color = vec3(0.93, 0.84, 0.68);
uniform vec3 moss_color : source_color = vec3(0.48, 0.58, 0.24);
uniform vec3 crack_color : source_color = vec3(0.30, 0.21, 0.17);
uniform float cracks : hint_range(0.0, 1.0) = 0.4;
uniform float moss : hint_range(0.0, 1.0) = 0.8;
uniform float plaster : hint_range(0.0, 1.0) = 0.5;
// Width and height of one block, in meters.
uniform vec2 block = vec2(1.5, 0.72);
instance uniform vec3 chunk_offset = vec3(0.0);

varying vec3 own_place;
varying vec3 own_facing;
varying vec3 facing;
varying flat vec2 own;

void vertex() {
	own_place = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)) + chunk_offset;
	own_facing = abs(NORMAL);
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// A number of its own for each piece. It stays when the piece falls.
	own = floor(MODEL_MATRIX[3].xz * 2.0) * 0.37;
}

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
	vec2 wall = own_place.xy;
	if (own_facing.x > own_facing.z && own_facing.x > own_facing.y) {
		wall = own_place.zy;
	} else if (own_facing.y > own_facing.z) {
		wall = own_place.xz;
	}
	float ragged = (flat_noise(wall * 1.7 + own) - 0.5) * 0.7 + (flat_noise(wall * 5.0) - 0.5) * 0.3;
	vec3 color = mix(dark_color, rock_color, clamp(facing.y * 0.40 + 0.72, 0.0, 1.0));

	vec2 grid = wall / block;
	grid.x += 0.5 * mod(floor(grid.y), 2.0);
	vec2 inside = (0.5 - abs(fract(grid) - 0.5)) * block;
	float luck = flat_hash(floor(grid) + floor(own));
	color *= mix(vec3(0.91, 0.91, 0.95), vec3(1.07, 1.04, 0.99), luck);
	color = mix(color, dark_color * 1.12, step(0.93, luck) * 0.45);
	float joint = 1.0 - flat_step(0.022, min(inside.x, inside.y));
	color = mix(color, dark_color * 0.82, joint * 0.62);

	// Plaster: a flat shape with a ragged edge and a thin shadow below it.
	float cover = flat_noise(wall * 0.42 + own * 3.0 + 5.0) + ragged * 0.28;
	float is_plaster = flat_step(1.0 - plaster * 0.62, cover) * (1.0 - step(0.5, own_facing.y));
	color = mix(color, dark_color * 0.95, (flat_step(1.0 - plaster * 0.62 - 0.035, cover) - is_plaster) * 0.4 * (1.0 - step(0.5, own_facing.y)));
	color = mix(color, plaster_color * mix(0.97, 1.03, luck), is_plaster * 0.9);

	if (cracks > 0.0) {
		float here = step(1.0 - cracks * 0.55, flat_noise(wall * 0.55 + own * 2.0 + 3.0) + 0.12);
		float gap = net(wall * 0.50 + own + (flat_noise(wall * 2.4) - 0.5) * 0.30);
		color = mix(color, crack_color, (1.0 - flat_step(0.024, gap)) * here * 0.9);
	}
	// It climbs up from the ground in tongues.
	float climb = own_place.y - 0.15 - 1.5 * pow(flat_noise(vec2(wall.x * 0.7, 1.0) + own), 2.0) + ragged * 0.6;
	float low = (1.0 - flat_step(0.0, climb)) * (1.0 - step(0.5, own_facing.y));
	color = mix(color, moss_color * 0.86, low * moss * 0.8);
	// On what is level it lies in patches, and the stone shows between them.
	float patches = flat_noise(own_place.xz * 0.55 + own * 1.7) + ragged * 0.35;
	color = mix(color, moss_color, moss * step(0.6, facing.y) * flat_step(0.52, patches));
	ALBEDO = color;
	// Warm light that the sunny ground throws back into the shade.
	EMISSION = color * vec3(0.13, 0.095, 0.05);
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5 + ragged;
}
