// The waterfalls behind the main menu: white threads that run down over blue.
// UV.x is the share across, UV.y the meters down. Vertex colour: width / 10, a
// luck number, and how far down it is from 0 to 1. Used by Vista.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.44, 0.60, 0.98);
uniform vec3 mid_color : source_color = vec3(0.72, 0.84, 1.0);
uniform vec3 foam_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float speed = 7.0;

void fragment() {
	float meters = UV.x * COLOR.r * 10.0 + COLOR.g * 40.0;
	float down = UV.y - TIME * speed;
	float threads = paint_noise(vec2(meters * 2.1, down * 0.13)) * 0.6 + paint_noise(vec2(meters * 5.0, down * 0.30)) * 0.4;
	vec3 color = mix(deep_color, mid_color, hard(0.36, threads));
	color = mix(color, foam_color, hard(0.55, threads));
	float border = min(UV.x, 1.0 - UV.x) * COLOR.r * 10.0;
	float torn = paint_noise(vec2(meters * 1.2, down * 0.22)) * 0.9;
	ALBEDO = color;
	// It thins out towards its foot, where it turns to mist.
	ALPHA = hard(0.16 + torn * 0.5 * smoothstep(0.0, 0.5, COLOR.b), border) * 0.94 * (1.0 - smoothstep(0.55, 0.95, COLOR.b + threads * 0.2));
}
