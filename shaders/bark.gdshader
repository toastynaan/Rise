// Tree bark: furrowed brown, with darker strips up the trunk and moss
// at its foot. Used by ForestLook.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/forest_light.gdshaderinc"

uniform vec3 bark_color : source_color = vec3(0.56, 0.36, 0.22);
uniform vec3 furrow_color : source_color = vec3(0.38, 0.23, 0.15);
uniform vec3 moss_color : source_color = vec3(0.34, 0.52, 0.18);

varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	float around = atan(place.z, place.x) * 3.0;
	// Four tiles around a trunk would be too fine, so it is laid by side.
	vec2 at = vec2(atan(place.z, place.x) / 6.28318 * SURFACE_SIZE, -place.y * 0.8);
	vec3 grain = surface(BARK, at);
	float strip = flat_noise(vec2(around * 1.6, place.y * 0.28));
	vec3 color = mix(furrow_color, bark_color, 0.35 + 0.65 * strip) * grain;
	vec2 spot = to_texel(vec2(around, place.y));
	float moss = flat_noise(vec2(spot.x * 0.9 + 4.0, spot.y * 0.8)) - place.y * 0.34 + (grain.g - 1.0) * 0.16;
	ALBEDO = mix(color, moss_color * 0.8 * surface(MOSS, at), step(0.40, moss));
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5;
}
