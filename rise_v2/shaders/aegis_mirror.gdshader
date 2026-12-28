shader_type spatial;
// A tall mirror of light. It bends what lies behind it a little and carries a
// slow band of light. UV.x is 0 in the middle and 1 at the frame.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.93, 0.66, 0.26);
uniform vec3 pale : source_color = vec3(1.0, 0.97, 0.86);
// 1 for the Dark Glass.
uniform float dark = 0.0;
instance uniform float strength = 1.0;

void fragment() {
	float left = strength * mix(0.3, 1.0, smoothstep(3.5, 9.0, length(VERTEX)));
	float heat = 1.2 - abs(UV.x - 0.92) / 0.085 - (1.0 - left) * 0.8;
	vec4 done = paint(heat, vec3(0.3, 0.16, 0.015), deep * 0.75, mix(deep, pale, 0.4), pale * 1.25);
	// Two hard bars of light slide over the glass, as in a drawn mirror.
	float slide = UV2.y * 2.2 + UV2.x * 1.6 - TIME * 1.7;
	float band = max(hard(0.8, sin(slide)), hard(0.95, sin(slide + 0.8)));
	vec3 glass = mix(vec3(0.55, 0.76, 0.95), vec3(0.06, 0.05, 0.12), dark);
	// Right before the camera only the frame is left, or it hides the player.
	float clear_glass = smoothstep(4.0, 9.0, length(VERTEX));
	float body = clamp((mix(0.3, 0.6, dark) + band * 0.4) * left * mix(0.25, 1.0, clear_glass), 0.0, 0.92) * step(UV.x, 0.95);
	done += vec4(mix(glass, pale, band * 0.85) * body, body) * (1.0 - done.a);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
