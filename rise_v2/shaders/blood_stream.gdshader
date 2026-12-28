shader_type spatial;
// A string of running blood on a cylinder. Lumps travel along it, and it
// thins out toward one end.
// Used by BloodFx.
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, fog_disabled, cull_back;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.15, 0.0, 0.005);
uniform vec3 bright : source_color = vec3(0.6, 0.015, 0.03);
uniform float opacity = 1.0;

void vertex() {
	float lump = 0.55 + 0.45 * sin(UV.y * 18.0 - TIME * 22.0 + NODE_POSITION_WORLD.x);
	VERTEX.xz *= mix(0.35, 1.0, lump);
}

void fragment() {
	float core = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float glint = hard(0.86, dot(NORMAL, normalize(vec3(-0.35, 0.6, 0.72))));
	vec4 done = paint(min(core, 0.7) + glint * 0.3 - (1.0 - opacity) * 0.8, deep * 0.4, deep * 2.0, bright, vec3(1.0, 0.55, 0.48));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
