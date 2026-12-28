// Thin crust over lava: nearly black plates with a net of glowing cracks, so
// that nobody takes it for safe ground. `heat` rises from 0 to 1 while a plate
// gives way: the cracks open and it turns red hot. Used by CrustPlate.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/forest_light.gdshaderinc"

uniform vec3 plate_color : source_color = vec3(0.14, 0.09, 0.11);
uniform vec3 edge_color : source_color = vec3(0.27, 0.15, 0.15);
uniform vec3 glow_color : source_color = vec3(1.0, 0.36, 0.07);
uniform vec3 core_color : source_color = vec3(1.0, 0.76, 0.32);
// How wide its cracks are when it is whole.
uniform float cracks = 0.050;
uniform float grain = 0.72;
instance uniform float heat : hint_range(0.0, 1.0) = 0.0;

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec2 net(vec2 at) {
	vec2 cell = floor(at);
	float first = 8.0;
	float second = 8.0;
	vec2 own = cell;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 other = cell + vec2(float(x), float(y));
			float gap = length(other + 0.12 + 0.76 * vec2(flat_hash(other), flat_hash(other + 31.7)) - at);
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
	float top = step(0.6, facing.y);
	vec2 wall = mix(vec2(place.x + place.z, place.y * 1.4), place.xz, top);
	vec2 cell = net(wall * grain);
	vec3 color = mix(plate_color, edge_color, step(0.55, cell.y));
	float open = cracks + heat * 0.20;
	float crack = 1.0 - flat_step(open, cell.x);
	float core = 1.0 - flat_step(open * 0.35, cell.x);
	vec3 hot = mix(glow_color, core_color, core);
	color = mix(color, glow_color * 0.5, heat * 0.55);
	ALBEDO = mix(color, hot, crack);
	EMISSION = hot * crack * (0.9 + heat * 1.3) + glow_color * heat * 0.22;
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5;
}
