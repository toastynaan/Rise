shader_type spatial;
// Moving inner power: lines that stream along UV.y, soft at the edges of
// UV.x when `soft_sides` is on. For the rolling wave and the held beam.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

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
	float line = smoothstep(0.5, 0.05, abs(fract(UV.x * lanes) - 0.5)) * smoothstep(0.0, 0.5, beat) * smoothstep(1.0, 0.6, beat);
	float top = smoothstep(crest.x - 0.2, crest.x, UV.y) * smoothstep(crest.y + 0.02, crest.y - 0.08, UV.y);
	float edge = soft_sides ? smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x) : 1.0;
	float low = smoothstep(0.0, 0.25, UV.y);
	float near = smoothstep(near_fade.x, near_fade.y, length(VERTEX));
	ALBEDO = mix(tint.rgb, pale.rgb, clamp(top + line * 0.5, 0.0, 1.0));
	ALPHA = clamp((body + line * 0.45 + top * 0.75) * edge * low * strength * near, 0.0, 0.92);
}
