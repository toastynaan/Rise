// The river: clear blue, fast water with flat shapes of light on it and foam
// along the banks. It turns red as the swarm drowns in it. Used by River. UV.x
// runs along the river in meters and UV.y goes from bank to bank, 0 to 1.
shader_type spatial;
render_mode depth_draw_opaque, cull_disabled, specular_disabled;

#include "res://shaders/forest_light.gdshaderinc"

uniform vec3 water_color : source_color = vec3(0.10, 0.44, 0.56);
uniform vec3 shallow_color : source_color = vec3(0.28, 0.68, 0.70);
uniform vec3 gleam_color : source_color = vec3(0.90, 0.98, 0.95);
uniform vec3 blood_color : source_color = vec3(0.40, 0.02, 0.03);
uniform float blood : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 at = vec2(UV.x, UV.y * 10.4);
	float middle = 1.0 - abs(UV.y * 2.0 - 1.0);
	float flow = TIME * mix(1.2, 3.4, middle);
	float wave = flat_noise(vec2(at.x * 0.28 - flow * 0.28, at.y * 1.1)) * 0.65 + flat_noise(vec2(at.x * 0.8 - flow * 0.8, at.y * 2.4)) * 0.35;
	vec3 color = mix(shallow_color, water_color, flat_step(0.22, middle + (wave - 0.5) * 0.25));
	color = mix(color, shallow_color * 0.8, flat_step(0.60, wave));
	float stain = flat_step(0.5, flat_noise(vec2(at.x * 0.09 - flow * 0.09, at.y * 0.4)) + blood - 0.35) * step(0.01, blood);
	color = mix(color, blood_color, stain * mix(0.6, 1.0, blood));
	float gleam = flat_step(0.76, wave);
	float foam = flat_step(0.80, wave + (1.0 - smoothstep(0.0, 0.16, middle)) * 0.5);
	ALBEDO = mix(color, gleam_color * mix(vec3(1.0), vec3(1.0, 0.35, 0.35), stain), max(gleam * 0.7, foam * 0.85));
	EMISSION = ALBEDO * 0.10;
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5 + (wave - 0.5) * 0.8;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
