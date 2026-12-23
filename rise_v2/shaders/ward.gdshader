// A warrior's shield of violet light: a rounded outline with a faint
// middle. INSTANCE_CUSTOM.x flares it when it is struck.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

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
	float outline = smoothstep(0.0, 0.05, edge) * (1.0 - smoothstep(0.05, 0.3, edge));
	float sheen = 0.5 + 0.5 * sin(p.y * 7.0 - TIME * 3.0 + phase);
	float inside = smoothstep(0.0, 0.06, edge);
	ALBEDO = COLOR.rgb * (0.7 + flare * 1.6);
	ALPHA = clamp(outline * 0.75 + inside * (0.07 + 0.08 * sheen + flare * 0.4), 0.0, 1.0);
}
