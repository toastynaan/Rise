// The lava of the Ember Realm: a few flat tones that drift, thin bright lines
// where they meet, and dark plates of crust that swim on it with a hot rim.
// It is its own light, so no shadow falls on it, and the haze dims it only a
// little: the rivers must be seen from the other end of the world. Used by
// EmberLook.paint_lava() for the rivers, the sea and the tide.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;

#include "res://shaders/flat_noise.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.60, 0.085, 0.035);
uniform vec3 body_color : source_color = vec3(0.93, 0.27, 0.045);
uniform vec3 gleam_color : source_color = vec3(1.0, 0.70, 0.25);
uniform vec3 crust_color : source_color = vec3(0.135, 0.060, 0.080);
uniform vec3 mist_color : source_color = vec3(0.60, 0.21, 0.17);
// 0.72 when the lava rests, more while the tide is up.
uniform float shine = 0.72;
uniform float crust : hint_range(0.0, 1.0) = 0.42;
uniform vec2 flow = vec2(0.20, 0.09);
uniform float sway = 0.05;
uniform float mist_begins = 60.0;
uniform float mist_ends = 420.0;
uniform float most_mist = 0.7;

varying vec3 place;

float flat_step(float edge, float value) {
	float soft = max(fwidth(value), 0.0001);
	return smoothstep(edge - soft, edge + soft, value);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sway * sin(TIME * 0.9 + place.x * 0.35 + place.z * 0.27);
}

// Floating plates: how far inside one this is, and a number of its own.
vec2 net(vec2 at) {
	vec2 cell = floor(at);
	float first = 8.0;
	float second = 8.0;
	vec2 own = cell;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 other = cell + vec2(float(x), float(y));
			vec2 spot = 0.5 + 0.34 * sin(TIME * 0.22 + 6.28 * vec2(flat_hash(other), flat_hash(other + 31.7)));
			float gap = length(other + spot - at);
			if (gap < first) {
				second = first;
				first = gap;
				own = other;
			} else if (gap < second) {
				second = gap;
			}
		}
	}
	return vec2(second - first, flat_hash(own + 2.1));
}

void fragment() {
	vec2 at = place.xz + flow * TIME;
	float bend = flat_noise(at * 0.22 + 11.0);
	float slow = flat_noise(at * 0.15 + bend) * 0.62 + flat_noise(at * 0.40 + TIME * 0.07) * 0.38;
	vec3 color = mix(deep_color, body_color, flat_step(0.36, slow));
	color = mix(color, mix(body_color, gleam_color, 0.42), flat_step(0.60, slow));
	color = mix(color, gleam_color, flat_step(0.74, slow));
	float light = 0.62 + 0.52 * shine;
	vec2 plate = net(at * 0.27);
	float swims = step(1.0 - crust, plate.y);
	float rim = flat_step(0.13, plate.x + (bend - 0.5) * 0.12) * swims;
	float inside = flat_step(0.19, plate.x + (bend - 0.5) * 0.12) * swims;
	color = mix(color, gleam_color * 0.92, rim);
	color = mix(color, crust_color * (0.8 + 0.5 * plate.y), inside);
	light = mix(light, 1.0, inside);
	float away = length((VIEW_MATRIX * vec4(place, 1.0)).xyz);
	ALBEDO = mix(color * light, mist_color, most_mist * smoothstep(mist_begins, mist_ends, away));
}
