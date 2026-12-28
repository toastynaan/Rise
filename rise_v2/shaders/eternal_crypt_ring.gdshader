// The reach of a soul lantern on the ground: a clear green ring with short
// marks that wander around it, and a faint field inside. Used by SoulRing.
// UV.x runs around the ring, UV.y from its inner to its outer edge.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 ring_color : source_color = vec3(0.36, 1.0, 0.52);
uniform float strength = 1.0;
uniform float marks = 24.0;

void fragment() {
	float line = step(0.80, UV.y) * step(UV.y, 0.93);
	float cell = fract(UV.x * marks - TIME * 0.12);
	float mark = step(0.42, cell) * step(cell, 0.58) * step(0.45, UV.y) * step(UV.y, 0.80);
	float field = smoothstep(0.0, 0.9, UV.y) * 0.13 * step(UV.y, 0.80);
	float pulse = 0.85 + 0.15 * sin(TIME * 2.2);
	ALBEDO = ring_color * mix(1.0, 1.5, line);
	ALPHA = clamp(line * 0.85 + mark * 0.55 + field, 0.0, 1.0) * strength * pulse;
}
