// A bright crescent for a cutting wave. Used by SlashWave.
// The front of the wave is the -Z edge of the flat quad it is drawn on.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(0.84, 0.86, 1.0);
uniform vec3 edge_color : source_color = vec3(0.6, 0.42, 0.86);
uniform float fade = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p - vec2(0.0, 0.4));
	// Thick in the middle, pointed at both ends.
	float taper = clamp(1.0 - p.x * p.x, 0.0, 1.0);
	float outer = 1.3;
	float inner = outer - 0.32 * taper;
	float band = smoothstep(inner - 0.04, inner + 0.04, radius) * (1.0 - smoothstep(outer - 0.04, outer, radius));
	band *= step(p.y, 0.4);
	float core = smoothstep(inner, outer, radius);
	ALBEDO = mix(edge_color, color, core);
	ALPHA = band * fade * 0.8;
}
