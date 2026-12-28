// Crystals that hold starlight: flat faces in a few tones, brighter toward the
// tip. Used by AstralLook.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/forest_light.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.16, 0.22, 0.55);
uniform vec3 tip_color : source_color = vec3(0.50, 0.90, 1.0);
uniform float shine = 0.75;

varying float rise;
varying vec3 facing;

void vertex() {
	rise = clamp(VERTEX.y, 0.0, 1.0);
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float tone = floor((0.5 + 0.5 * dot(facing, normalize(vec3(0.5, 0.35, 0.6)))) * 4.0) / 4.0;
	vec3 color = mix(deep_color, tip_color, clamp(rise * 0.65 + tone * 0.45, 0.0, 1.0));
	ALBEDO = color * 0.75;
	EMISSION = color * shine * (0.35 + 0.65 * rise * tone);
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5;
}
