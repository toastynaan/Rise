// Water, lava or whatever else fills the pits of a world: a few flat tones that
// drift, with a bright line at the shapes' edges. Used by WorldHazard.
//
// `crust` above 0 lays dark plates over it, with the light between them: lava.
shader_type spatial;
render_mode specular_disabled, cull_disabled;

#include "res://shaders/forest_light.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.03, 0.12, 0.18);
uniform vec3 shallow_color : source_color = vec3(0.08, 0.32, 0.38);
uniform vec3 gleam_color : source_color = vec3(0.55, 0.95, 1.0);
uniform vec3 crust_color : source_color = vec3(0.10, 0.05, 0.06);
uniform float shine = 0.4;
uniform float crust : hint_range(0.0, 1.0) = 0.0;
uniform vec2 flow = vec2(0.10, 0.04);
uniform float blood : hint_range(0.0, 1.0) = 0.0;
uniform float sway = 0.05;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sway * sin(TIME * 0.9 + place.x * 0.35 + place.z * 0.27);
}

vec2 net(vec2 at) {
	vec2 cell = floor(at);
	float first = 8.0;
	float second = 8.0;
	vec2 own = cell;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 other = cell + vec2(float(x), float(y));
			vec2 spot = 0.5 + 0.36 * sin(TIME * 0.35 + 6.28 * vec2(flat_hash(other), flat_hash(other + 31.7)));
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
	vec2 at = place.xz + flow * TIME * 4.0;
	float slow = flat_noise(at * 0.16) * 0.65 + flat_noise(at * 0.47 + TIME * 0.12) * 0.35;
	vec3 color = mix(deep_color, shallow_color, 0.5 * flat_step(0.42, slow) + 0.5 * flat_step(0.60, slow));
	float line = smoothstep(0.012, 0.0, abs(slow - 0.60)) + flat_step(0.80, slow);
	color = mix(color, gleam_color, clamp(line, 0.0, 1.0));
	float light = 0.35 + 0.65 * flat_step(0.50, slow) + line;
	if (crust > 0.0) {
		vec2 plate = net(at * 0.30);
		float covered = flat_step(0.10 + 0.22 * (1.0 - crust), plate.x) * step(1.0 - crust, plate.y);
		color = mix(color, crust_color * (0.8 + 0.5 * plate.y), covered);
		light *= 1.0 - covered;
	}
	color = mix(color, vec3(0.30, 0.01, 0.02), blood * 0.8);
	ALBEDO = color;
	EMISSION = color * shine * light;
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5;
}
