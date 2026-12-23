// The faint wall of moved air above and below a cut that hangs in the air.
// Brightest at the cut and gone at every border. Used by CrossCut.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(0.6, 0.74, 1.0);
uniform float strength = 0.3;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float height = exp(-abs(p.y) * 4.0) * (1.0 - abs(p.y));
	float ends = 1.0 - p.x * p.x;
	float shimmer = 0.8 + 0.2 * sin(p.x * 22.0 + TIME * 6.0);
	ALBEDO = color;
	ALPHA = height * ends * shimmer * strength;
}
