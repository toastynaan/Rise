shader_type spatial;
// Moving inner power: lines that stream along UV.y, soft at the edges of
// UV.x when `soft_sides` is on. For the rolling wave and the held beam.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.27, 0.55, 1.0, 1.0);
uniform vec4 pale : source_color = vec4(0.88, 0.96, 1.0, 1.0);
uniform float strength = 1.0;
uniform float speed = 2.2;
uniform float lanes = 16.0;
uniform float body = 0.2;
uniform bool soft_sides = true;
// Where along UV.y the bright crest is, and how it ends.
uniform vec2 crest = vec2(0.8, 1.0);
uniform vec2 near_fade = vec2(0.8, 2.2);

float hash(float n) {
	return fract(sin(n * 91.7) * 4375.5);
}

void fragment() {
	float lane = floor(UV.x * lanes);
	float beat = fract(UV.y * 1.3 - TIME * speed * (0.7 + 0.6 * hash(lane)) + hash(lane + 3.0));
	float width = smoothstep(0.0, 0.5, beat) * smoothstep(1.0, 0.6, beat);
	float line = 1.0 - abs(fract(UV.x * lanes) - 0.5) * 2.0 / max(width, 0.001);
	float top = smoothstep(crest.x - 0.22, crest.x, UV.y) * smoothstep(crest.y + 0.02, crest.y - 0.06, UV.y);
	float edge = soft_sides ? smoothstep(0.0, 0.14, UV.x) * smoothstep(1.0, 0.86, UV.x) : 1.0;
	float low = smoothstep(0.0, 0.25, UV.y);
	float near = smoothstep(near_fade.x, near_fade.y, length(VERTEX));
	float curl = paint_noise(vec2(UV.x * lanes * 0.7, UV.y * 5.0 - TIME * speed * 2.0));
	float heat = max(max(top * (0.75 + 0.6 * curl), line * 0.72), body * 1.3 + (curl - 0.5) * 0.35);
	heat = heat * strength - (1.0 - edge * low) * 0.8 - (1.0 - near) * 0.7;
	vec4 done = paint(heat, tint.rgb * 0.1, tint.rgb * 0.4, tint.rgb, pale.rgb * 1.25);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
