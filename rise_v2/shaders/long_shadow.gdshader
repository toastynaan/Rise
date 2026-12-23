// A long black shadow of the player on the floor, with a pale seam of souls
// at its edge. Used by ShadowStrip. The plane runs from the feet (UV.y = 1)
// to the head (UV.y = 0).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 seam : source_color = vec3(0.36, 0.95, 0.7);
uniform vec3 violet : source_color = vec3(0.16, 0.05, 0.3);
uniform float strength = 1.0;

// Distance to a rounded bar from a to b, in the shadow's own measure.
float bar(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

void fragment() {
	// x from -0.5 to 0.5, y from 0 at the feet to 2 at the head.
	vec2 p = vec2(UV.x - 0.5, (1.0 - UV.y) * 2.0);
	p.x += sin(p.y * 9.0 - TIME * 3.0) * 0.018 + sin(p.y * 23.0 + TIME * 5.0) * 0.008;
	float d = length((p - vec2(0.0, 1.76)) * vec2(1.0, 0.8)) - 0.15;
	d = min(d, bar(p, vec2(0.0, 0.85), vec2(0.0, 1.42), 0.24));
	d = min(d, bar(p, vec2(-0.12, 0.0), vec2(-0.11, 0.8), 0.1));
	d = min(d, bar(p, vec2(0.12, 0.0), vec2(0.11, 0.8), 0.1));
	d = min(d, bar(p, vec2(-0.36, 0.75), vec2(-0.27, 1.4), 0.075));
	d = min(d, bar(p, vec2(0.36, 0.75), vec2(0.27, 1.4), 0.075));
	float inside = 1.0 - smoothstep(-0.03, 0.012, d);
	float edge = smoothstep(-0.03, -0.004, d) * (1.0 - smoothstep(0.0, 0.014, d)) * (0.45 + 0.3 * sin(p.y * 7.0 - TIME * 4.0));
	float haze = (1.0 - smoothstep(0.0, 0.16, d)) * 0.35;
	ALBEDO = mix(mix(violet * 0.12, violet, haze), seam, edge * 0.85);
	ALPHA = clamp(inside * 0.84 + edge * 0.5 + haze * 0.6, 0.0, 0.92) * strength * smoothstep(0.0, 0.12, p.y);
}
