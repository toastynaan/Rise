// The faint wall of moved air above and below a cut that hangs in the air.
// Brightest at the cut and gone at every border. Used by CrossCut.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 color : source_color = vec3(0.6, 0.74, 1.0);
uniform float strength = 0.3;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// Short strokes of air that run along the cut.
	float lane = floor(p.y * 9.0);
	float own = paint_hash(vec2(lane, 4.0));
	float run = fract(p.x * 0.5 + own * 3.0 - TIME * (1.2 + own));
	float room = sin(clamp(run / 0.6, 0.0, 1.0) * PI) * (1.0 - abs(p.y)) * (1.0 - p.x * p.x);
	float heat = (1.0 - abs(fract(p.y * 9.0) - 0.5) * 2.0 / max(room, 0.001)) * 0.7 * clamp(strength * 3.0, 0.0, 1.0);
	vec4 done = paint(heat, color * 0.12, color * 0.5, color, vec3(1.0));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
