// A soul in flight: a drop of pale light with a thin tail. The mesh is a
// lathe along Z. UV.y is 0 at its nose and 1 at the end of its tail.
// COLOR tints it. INSTANCE_CUSTOM x = seed, y = strength (0 to 1).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 pale : source_color = vec3(0.9, 1.0, 0.96);
uniform vec2 near_fade = vec2(1.2, 3.0);

varying flat vec2 custom;

void vertex() {
	custom = INSTANCE_CUSTOM.xy;
	float tail = UV.y * UV.y;
	VERTEX.x += sin(TIME * 13.0 + UV.y * 7.0 + custom.x * 30.0) * 0.11 * tail;
	VERTEX.y += cos(TIME * 11.0 + UV.y * 6.0 + custom.x * 21.0) * 0.11 * tail;
}

void fragment() {
	float middle = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float near = smoothstep(near_fade.x, near_fade.y, length(VERTEX));
	// Ink at its outline, then colour, and a pale heart in its head.
	float heat = middle * 1.35 - UV.y * 0.5;
	heat -= (1.0 - clamp(custom.y, 0.0, 1.0)) * 0.8 + (1.0 - near) * 0.6;
	vec4 done = paint(heat, COLOR.rgb * 0.1, COLOR.rgb * 0.42, COLOR.rgb, pale * 1.2);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
