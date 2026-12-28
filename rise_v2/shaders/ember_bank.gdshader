// Black basalt that stands in lava: the banks of the rivers, the columns at
// the edge of the world, stepping stones. Upright columns in a few flat tones.
// What is close above the lava shines in its light, in two steps with a clear
// edge. What one can stand on stays cool and violet.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/forest_light.gdshaderinc"

uniform vec3 rock_color : source_color = vec3(0.285, 0.258, 0.315);
uniform vec3 dark_color : source_color = vec3(0.105, 0.088, 0.125);
uniform vec3 glow_color : source_color = vec3(1.0, 0.34, 0.08);
uniform float lava_level = -0.35;
// How high the light of the lava reaches, in meters.
uniform float reach = 1.7;
uniform float shine = 0.5;

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float top = flat_step(0.72, facing.y);
	float own = flat_hash(floor(facing.xz * 3.0 + 0.5) + floor(vec2(place.x + place.z, place.x - place.z) * 0.55));
	vec3 color = mix(dark_color, rock_color, clamp(0.18 + 0.34 * own + 0.62 * top, 0.0, 1.0));
	float ragged = flat_noise(vec2((place.x + place.z) * 0.8, place.y * 0.7)) - 0.5;
	float rise = place.y - lava_level + ragged * 0.7;
	float near = (1.0 - flat_step(reach * 0.22, rise)) * (1.0 - top);
	float far = (1.0 - flat_step(reach, rise)) * (1.0 - top);
	ALBEDO = mix(color, glow_color * 0.40, 0.30 * far + 0.4 * near);
	EMISSION = glow_color * shine * (0.10 * far + 0.46 * near) * (0.9 + 0.1 * sin(TIME * 1.3 + place.x * 0.2));
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5 + ragged;
}
