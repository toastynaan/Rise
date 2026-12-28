// Lava on the move: falls from the cliffs, and the spout of a geyser. Long
// flat streaks in three tones. UV.y runs along the way it flows. Used by
// EmberEdge and Geyser.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/flat_noise.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.62, 0.10, 0.04);
uniform vec3 body_color : source_color = vec3(1.0, 0.36, 0.06);
uniform vec3 core_color : source_color = vec3(1.0, 0.74, 0.30);
// How fast it runs, how many streaks there are across it, how bright it is.
uniform float speed = 0.35;
uniform float streaks = 7.0;
uniform float energy = 1.2;
// How ragged the sides and the end are.
uniform float ragged = 0.25;

void fragment() {
	float along = UV.y * 3.0 - TIME * speed * 3.0;
	float wide = flat_noise(vec2(UV.x * streaks * 0.6 + 3.0, along * 0.8));
	float thin = flat_noise(vec2(UV.x * streaks * 2.2, along * 2.0 + 9.0));
	float heat = wide * 0.65 + thin * 0.35;
	float side = min(UV.x, 1.0 - UV.x) * 2.0;
	if (side + (thin - 0.5) * ragged < ragged * 0.35) {
		discard;
	}
	vec3 color = mix(deep_color, body_color, step(0.36, heat));
	color = mix(color, core_color, step(0.60, heat));
	ALBEDO = color * energy;
}
