shader_type spatial;
// A taut string of blood on a cylinder. It trembles, and beads run along
// it. Used by RedStrings.
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, fog_disabled, cull_back;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.3, 0.0, 0.01);
uniform vec3 bright : source_color = vec3(1.0, 0.06, 0.07);

void vertex() {
	float middle = sin(UV.y * PI);
	float bead = pow(0.5 + 0.5 * sin(UV.y * 30.0 - TIME * 26.0 + NODE_POSITION_WORLD.x * 3.0), 8.0);
	VERTEX.xz *= 0.55 + bead * 0.9;
	VERTEX.x += middle * sin(TIME * 70.0 + NODE_POSITION_WORLD.z * 5.0) * 0.9;
}

void fragment() {
	float core = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec4 done = paint(core * 0.95, deep * 0.2, deep * 1.4, bright * vec3(0.9, 0.7, 0.7), vec3(1.0, 0.55, 0.48) * 1.1);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
