shader_type spatial;
// A tall mirror of light. It bends what lies behind it a little and carries a
// slow band of light. UV.x is 0 in the middle and 1 at the frame.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 deep : source_color = vec3(0.93, 0.66, 0.26);
uniform vec3 pale : source_color = vec3(1.0, 0.97, 0.86);
// 1 for the Dark Glass.
uniform float dark = 0.0;
instance uniform float strength = 1.0;

void fragment() {
	float frame = smoothstep(0.84, 0.88, UV.x);
	float band = smoothstep(0.75, 1.0, sin(UV2.y * 2.2 + UV2.x * 1.6 - TIME * 1.7));
	float second = smoothstep(0.93, 1.0, sin(UV2.y * 2.2 + UV2.x * 1.6 - TIME * 1.7 + 0.8));
	vec3 glass = mix(vec3(0.75, 0.85, 0.95), vec3(0.06, 0.05, 0.12), dark);
	ALBEDO = mix(mix(glass, pale, band * 0.8), mix(deep, pale, 0.45), frame);
	float inside = mix(0.13, 0.42, dark) + band * 0.22 + second * 0.2;
	float near = smoothstep(3.5, 9.0, length(VERTEX));
	ALPHA = clamp(mix(inside, 0.95, frame), 0.0, 1.0) * strength * mix(0.25, 1.0, near);
}
