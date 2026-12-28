shader_type spatial;
// The Brand: the outline of a small shield that glows on chest and back of a
// Branded body. INSTANCE_CUSTOM.x = seed,
// y = the height of the middle of the chest. `pulse` flares when the barrier is
// struck, on all of them at once.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 tint : source_color = vec3(1.0, 0.72, 0.28);
uniform vec3 pale : source_color = vec3(1.0, 0.96, 0.8);
uniform float pulse = 0.0;

varying vec3 rest;
varying flat float seed;
varying flat float chest;

void vertex() {
	rest = VERTEX;
	seed = INSTANCE_CUSTOM.x;
	chest = INSTANCE_CUSTOM.y;
}

void fragment() {
	vec2 p = vec2(rest.x, rest.y - chest) / vec2(0.17, 0.22);
	float width = p.y > 0.0 ? 1.0 : sqrt(clamp(1.0 - p.y * p.y, 0.0, 1.0));
	float edge = min(width - abs(p.x), 0.95 - p.y);
	float outline = hard(0.0, edge) * (1.0 - hard(0.25, edge));
	float inside = hard(0.0, edge);
	float ink = hard(-0.12, edge) - inside;
	float cross_mark = max(1.0 - hard(0.1, abs(p.x)), 1.0 - hard(0.1, abs(p.y - 0.25))) * inside;
	float beat = 0.8 + 0.2 * sin(TIME * 4.0 + seed * 20.0);
	ALBEDO = mix(mix(tint, pale, clamp(pulse + outline * 0.45, 0.0, 1.0)), tint * 0.12, clamp(ink, 0.0, 1.0));
	ALPHA = clamp((outline * 0.95 + cross_mark * 0.6 + inside * (0.1 + 0.8 * pulse)) * beat + ink * 0.8, 0.0, 1.0);
}
