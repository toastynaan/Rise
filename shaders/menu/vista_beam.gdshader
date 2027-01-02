// The beam of light that rises out of the castle behind the main menu. On a
// quad that turns to the camera around its upright axis. Used by Vista.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 rim_color : source_color = vec3(0.45, 0.16, 1.0);
uniform vec3 mid_color : source_color = vec3(0.78, 0.36, 1.0);
uniform vec3 core_color : source_color = vec3(1.0, 0.80, 1.0);
// The quad in meters, and half the width of the beam itself.
uniform vec2 extent = vec2(26.0, 150.0);
uniform float half_width = 0.95;

void vertex() {
	vec3 away = normalize((CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz) * vec3(1.0, 0.0, 1.0));
	vec3 side = cross(vec3(0.0, 1.0, 0.0), away);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(MODEL_MATRIX[3].xyz + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0), 1.0)).xyz;
}

void fragment() {
	float x = abs(UV.x - 0.5) * extent.x;
	float up = (1.0 - UV.y) * extent.y;
	float flow = paint_noise(vec2(UV.x * 30.0, up * 0.07 - TIME * 1.6));
	float pulse = 0.94 + 0.06 * sin(TIME * 1.7);
	float border = half_width * (0.80 + 0.35 * flow) * pulse * (1.0 + 1.3 * exp(-up * 0.22));
	float heat = 1.0 - x / border;
	vec3 color = rim_color * hard(0.0, heat) * 0.55;
	color = mix(color, mid_color, hard(0.34, heat));
	color = mix(color, core_color, hard(0.72, heat));
	// The air around it shines too.
	color += rim_color * 0.42 * exp(-x * 0.42) * pulse;
	color += mid_color * 0.55 * exp(-length(vec2(x * 0.5, up)) * 0.20);
	color *= 1.0 - smoothstep(0.62, 1.0, 1.0 - UV.y);
	ALBEDO = color * (1.0 - smoothstep(0.38, 0.5, abs(UV.x - 0.5)));
}
