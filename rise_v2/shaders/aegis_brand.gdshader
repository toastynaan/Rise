shader_type spatial;
// The Brand: the outline of a small shield that glows on chest and back of a
// Branded body. INSTANCE_CUSTOM.x = seed. `pulse` flares when the barrier is
// struck, on all of them at once.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.72, 0.28);
uniform vec3 pale : source_color = vec3(1.0, 0.96, 0.8);
uniform float pulse = 0.0;

varying vec3 rest;
varying flat float seed;

void vertex() {
	rest = VERTEX;
	seed = INSTANCE_CUSTOM.x;
}

void fragment() {
	vec2 p = vec2(rest.x, rest.y - 1.27) / vec2(0.17, 0.22);
	float width = p.y > 0.0 ? 1.0 : sqrt(clamp(1.0 - p.y * p.y, 0.0, 1.0));
	float edge = min(width - abs(p.x), 0.95 - p.y);
	float outline = smoothstep(-0.02, 0.05, edge) * (1.0 - smoothstep(0.2, 0.32, edge));
	float inside = smoothstep(0.0, 0.05, edge);
	float cross_mark = max(1.0 - smoothstep(0.06, 0.14, abs(p.x)), 1.0 - smoothstep(0.06, 0.14, abs(p.y - 0.25))) * inside;
	float beat = 0.8 + 0.2 * sin(TIME * 4.0 + seed * 20.0);
	ALBEDO = mix(tint, pale, clamp(pulse + outline * 0.3, 0.0, 1.0));
	ALPHA = clamp((outline * 0.95 + cross_mark * 0.6 + inside * (0.1 + 0.8 * pulse)) * beat, 0.0, 1.0);
}
