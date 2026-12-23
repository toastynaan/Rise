// A pool of living shadow on the floor: black in the middle, with a violet
// rim that crawls. Used by FingerMark and Grave Step.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 color : source_color = vec3(0.6, 0.28, 1.0);
uniform float fade = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float turn = atan(p.y, p.x);
	float r = length(p) + 0.06 * sin(turn * 5.0 + TIME * 3.0) + 0.04 * sin(turn * 9.0 - TIME * 4.0);
	float body = 1.0 - smoothstep(0.55, 0.85, r);
	float rim = smoothstep(0.45, 0.7, r) * (1.0 - smoothstep(0.7, 0.95, r));
	ALBEDO = color * rim * 1.6;
	ALPHA = clamp(body * 0.8 + rim * 0.55, 0.0, 1.0) * fade;
}
