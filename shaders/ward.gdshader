// A warrior's shield of violet light: a rounded outline with a faint
// middle. INSTANCE_CUSTOM.x flares it when it is struck.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

varying float flare;
varying float phase;

void vertex() {
	flare = INSTANCE_CUSTOM.x;
	phase = INSTANCE_CUSTOM.y;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// A kite shield: straight on top, drawn to a point below.
	float width = 0.9 * sqrt(clamp(1.0 - pow(max(p.y, -0.3) * 0.72 + 0.28, 2.0), 0.0, 1.0));
	float edge = min(width - abs(p.x), min(p.y + 0.92, 0.92 - p.y));
	float outline = 1.15 - abs(edge - 0.13) / 0.12;
	float sheen = 0.5 + 0.5 * sin(p.y * 7.0 + p.x * 3.0 - TIME * 3.0 + phase);
	float heat = max(outline * (0.75 + flare * 0.5), step(0.0, edge) * flare * 0.85);
	vec4 done = paint(heat, COLOR.rgb * 0.1, COLOR.rgb * 0.45, COLOR.rgb, mix(COLOR.rgb, vec3(1.0), 0.75) * 1.2);
	float glass = hard(0.0, edge) * (0.1 + 0.12 * hard(0.72, sheen));
	done += vec4(COLOR.rgb * glass, glass) * (1.0 - done.a);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
