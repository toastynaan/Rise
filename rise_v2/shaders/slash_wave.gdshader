// The thin steel crescent of a cutting wave. Used by SlashWave.
// The front of the wave is the -Z edge of the flat quad it is drawn on.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(0.88, 0.93, 1.0);
uniform vec3 streak_color : source_color = vec3(0.42, 0.52, 0.78);
// Half the width of the quad in meters. Keeps the edge equally thin on
// wide and narrow waves.
uniform float half_width = 1.9;
uniform float fade = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// The edge is a shallow bow. `behind` is the distance behind it.
	float bow = -0.92 + 0.95 * p.x * p.x;
	float behind = p.y - bow;
	float taper = clamp(1.0 - p.x * p.x, 0.0, 1.0);
	float width = 0.13 / half_width * (0.25 + 0.75 * taper);
	float edge = step(0.0, behind) * (1.0 - smoothstep(width * 0.55, width, behind));
	// Short, fine streaks of moved air trail the edge.
	float lines = smoothstep(0.55, 0.95, abs(sin(p.x * 47.0 + sin(p.x * 13.0) * 4.0)));
	float streak = step(0.0, behind) * exp(-behind * 4.5) * lines * 0.3 * taper;
	ALBEDO = mix(streak_color, color, edge);
	ALPHA = max(edge * smoothstep(0.0, 0.08, taper), streak) * smoothstep(0.0, 0.25, fade);
}
