// The river: dark, fast water with broken light on it and foam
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
	// In the pixels of the textures, as everything else.
	vec2 at = to_texel(vec2(UV.x, UV.y * 10.4) * 0.5) * 2.0;
	float across = at.y / 10.4;
	float middle = 1.0 - abs(across * 2.0 - 1.0);
	float flow = floor(TIME * 12.0) / 12.0 * mix(1.2, 3.4, 0.7);
	float wave = flat_noise(vec2(at.x * 0.28 - flow * 0.28, at.y * 1.1)) * 0.5 + flat_noise(vec2(at.x * 0.8 - flow * 0.8, at.y * 2.4)) * 0.3 + flat_noise(vec2(at.x * 2.3 - flow * 2.3, at.y * 6.0)) * 0.2;
	vec3 color = mix(shallow_color, water_color, smoothstep(0.05, 0.55, middle + (wave - 0.5) * 0.35));
	color *= mix(0.70, 1.30, smoothstep(0.25, 0.75, wave));
	float stain = smoothstep(0.35, 0.65, flat_noise(vec2(at.x * 0.09 - flow * 0.09, at.y * 0.4)) + blood - 0.35) * step(0.01, blood);
	color = mix(color, blood_color, stain * mix(0.6, 1.0, blood));
	// The sky lies on the water where one looks along it.
	float skim = pow(1.0 - clamp(dot(normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), VIEW), 0.0, 1.0), 3.0);
	color = mix(color, gleam_color * 0.62, skim * 0.5 * (1.0 - stain));
	float gleam = smoothstep(0.70, 0.78, wave);
	float foam = step(0.84, wave + (1.0 - smoothstep(0.0, 0.14, middle)) * 0.5);
	ALBEDO = mix(color, gleam_color * mix(vec3(1.0), vec3(1.0, 0.35, 0.35), stain), max(gleam * 0.30, foam * 0.5));
	EMISSION = ALBEDO * 0.05;
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5 + (wave - 0.5) * 0.8;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
