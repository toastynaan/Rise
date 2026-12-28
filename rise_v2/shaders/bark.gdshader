// Tree bark: nearly black, with a few long lighter strips up the trunk.
// Used by ForestLook.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/forest_light.gdshaderinc"

uniform vec3 bark_color : source_color = vec3(0.14, 0.14, 0.19);
uniform vec3 furrow_color : source_color = vec3(0.07, 0.075, 0.115);

varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	float around = atan(place.z, place.x) * 3.0;
	float strip = flat_noise(vec2(around * 1.6, place.y * 0.28));
	ALBEDO = mix(furrow_color, bark_color, flat_step(0.6, strip));
	ROUGHNESS = 1.0;
	moon_share = 1.0;
	light_wobble = 0.5;
}
