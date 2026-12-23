// A thin arc of steel that sweeps across a flat quad and thins out behind
// its leading end. Used by BladeArc.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(0.86, 0.91, 1.0);
uniform vec3 tail_color : source_color = vec3(0.32, 0.42, 0.66);
// How far the sweep has come, from 0 to 1.
uniform float progress = 0.0;
// The angle of the whole arc, in radians, centred on the top of the quad.
uniform float sweep = 2.6;
// Thickness of the edge, as a share of the radius.
uniform float thickness = 0.03;
uniform float fade = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	float along = (atan(p.x, -p.y) + sweep * 0.5) / sweep;
	// 1 at the leading end, 0 at the end of the tail.
	float body = 1.0 - (progress - along) / 0.75;
	if (along < 0.0 || along > min(progress, 1.0) || body < 0.0) {
		discard;
	}
	float taper = sin(clamp(along, 0.0, 1.0) * PI);
	float width = thickness * (0.25 + 0.75 * taper);
	float edge = 1.0 - smoothstep(width * 0.6, width, abs(radius - 0.94));
	// A faint sheet of moved air inside the edge.
	float sheet = smoothstep(0.62, 0.94, radius) * step(radius, 0.94) * 0.12;
	ALBEDO = mix(tail_color, color, max(edge * body, 0.0));
	ALPHA = max(edge, sheet) * body * body * fade;
}
