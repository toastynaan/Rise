// Fire of the Ember Realm: a flat tongue of flame in three tones with hard
// edges, on a card that turns to the camera. Many of them are one batch, see
// EmberLook.add_fires(). Where a card stands makes it burn in its own time.
// It fades right in front of the camera, so that it never hides the player.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/flat_noise.gdshaderinc"
#include "res://shaders/near_fade.gdshaderinc"

uniform vec3 edge_color : source_color = vec3(0.80, 0.13, 0.05);
uniform vec3 body_color : source_color = vec3(1.0, 0.40, 0.07);
uniform vec3 core_color : source_color = vec3(1.0, 0.78, 0.32);
uniform float energy = 1.25;

varying flat float seed;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	seed = fract(origin.x * 0.731 + origin.z * 0.417 + origin.y * 0.19) * 9.0;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 view = INV_VIEW_MATRIX[3].xyz - origin;
	view.y = 0.0;
	view = normalize(view + vec3(0.0001));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), view));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side * size.x, 0.0), vec4(0.0, size.y, 0.0, 0.0), vec4(view, 0.0), vec4(origin, 1.0));
}

void fragment() {
	if (is_too_near(length(VERTEX), vec2(4.5, 8.0), FRAGCOORD.xy)) {
		discard;
	}
	float height = 1.0 - UV.y;
	float time = TIME * 1.35 + seed * 3.0;
	float low = flat_noise(vec2(UV.x * 2.6 + seed * 9.0, height * 2.0 - time * 1.5));
	float fine = flat_noise(vec2(UV.x * 6.0 - seed * 5.0, height * 4.6 - time * 2.6));
	float x = (UV.x - 0.5) * 2.0 + (low - 0.5) * 1.1 * height;
	float width = 0.78 * smoothstep(-0.06, 0.20, height) * pow(max(1.0 - height, 0.0), 0.85);
	float inside = width - abs(x) + (fine - 0.55) * 0.34 * (0.3 + height);
	if (inside < 0.03) {
		discard;
	}
	vec3 color = mix(edge_color, body_color, step(0.15, inside));
	color = mix(color, core_color, step(0.36, inside + 0.10 * (1.0 - height)));
	ALBEDO = color * energy;
}
