// The ground of the Forgotten Kingdom: a meadow that has taken back a paved
// city. Streets are laid with large slabs, plazas with wide square ones, and
// where slabs are gone the meadow comes through. Steep ground is cut stone.
// Used by ForgottenKingdom with the colours of its WorldMood.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/forest_light.gdshaderinc"
#include "res://shaders/meadow.gdshaderinc"
#include "res://shaders/forgotten_kingdom_paving.gdshaderinc"

// Red is street, green is plaza, blue is cracks with cold light in them.
uniform sampler2D paths : filter_linear, repeat_disable;
uniform float map_size = 240.0;
uniform vec3 path_color : source_color = vec3(0.86, 0.74, 0.56);
uniform vec3 plaza_color : source_color = vec3(0.80, 0.70, 0.56);
uniform vec3 steep_color : source_color = vec3(0.60, 0.48, 0.36);
uniform vec3 vein_color : source_color = vec3(0.35, 0.95, 0.92);
uniform float vein_shine = 1.4;

varying vec3 place;
varying vec3 up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
}

void fragment() {
	vec2 at = place.xz;
	vec3 worn = texture(paths, at / map_size + 0.5).rgb;
	float ragged = get_ragged(at);
	vec3 color = get_meadow(at);
	// Flat patches of deeper green, so that the meadow is painted and not smooth.
	color *= mix(1.0, 0.88, flat_step(0.58, flat_noise(at * 0.21 + 40.0) + ragged * 0.25));

	vec3 slab = get_slab(at);
	float street = flat_step(0.5, worn.r + ragged * 0.55);
	// Corners are worn off, so the edge of a slab is not quite straight.
	float laid = street * (1.0 - slab.z) * flat_step(0.030 + 0.05 * max(ragged, 0.0), slab.x);
	// Between the slabs lies earth with moss on it.
	vec3 earth = mix(path_color * 0.66, meadow_color, 0.30);
	color = mix(color, earth, street * (1.0 - slab.z));
	vec3 stone = path_color * mix(0.88, 1.07, slab.y);
	stone = mix(stone, path_color * vec3(0.84, 0.80, 0.80), step(0.90, slab.y));
	// Large areas are paler, where feet have walked.
	stone *= mix(0.95, 1.05, flat_step(0.52, flat_noise(at * 0.13 + 70.0) + ragged * 0.2));
	color = mix(color, stone, laid);

	vec2 wide = at / 1.8;
	vec2 edge = (0.5 - abs(fract(wide) - 0.5)) * 1.8;
	float own = flat_hash(floor(wide) + 5.0);
	float plaza = flat_step(0.5, worn.g + ragged * 0.35);
	float gone = step(own * 0.50 + flat_noise(floor(wide) * 0.23 + 9.0) * 0.7, 0.25);
	vec3 tile = plaza_color * mix(0.92, 1.07, own);
	// Every other tile is of a darker stone.
	tile *= mix(vec3(1.0), vec3(0.86, 0.84, 0.88), mod(floor(wide.x) + floor(wide.y), 2.0) * 0.75);
	tile = mix(tile, plaza_color * 0.72, 1.0 - flat_step(0.026, min(edge.x, edge.y)));
	color = mix(color, tile, plaza * (1.0 - gone));

	float steep = 1.0 - flat_step(0.80, up.y + ragged * 0.05);
	float layer = step(0.5, fract(place.y * 0.55 + 0.25 * flat_noise(at * 0.2)));
	color = mix(color, steep_color * mix(0.88, 1.06, layer), steep);

	vec2 crack = (0.5 - abs(fract(at * 0.31 + ragged * 0.35) - 0.5)) / 0.31;
	float shine = (1.0 - flat_step(0.06, min(crack.x, crack.y))) * flat_step(0.4, worn.b + ragged * 0.5);
	ALBEDO = mix(color, vein_color, shine);
	EMISSION = color * vec3(0.07, 0.06, 0.04) + vein_color * (shine * vein_shine + smoothstep(0.2, 1.0, worn.b) * 0.16);
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5 + ragged;
}
