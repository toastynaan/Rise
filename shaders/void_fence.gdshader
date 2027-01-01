shader_type spatial;
// The low fence of a Sealed Cell: thin upright bars of violet light that
// fade toward the top. Used by RiftCell.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.72, 0.3, 1.0);

void fragment() {
	float up = 1.0 - UV.y;
	float cell = UV.x * 36.0;
	float tall = 0.55 + 0.45 * paint_hash(vec2(floor(cell), 3.0));
	float bar = 1.0 - abs(fract(cell) - 0.5) * 2.0 / max(0.5 * (1.0 - up / tall), 0.001);
	float heat = max(bar * 0.95 * step(up, tall), 0.6 - up * 5.0);
	vec4 done = paint(heat, vec3(0.012, 0.0, 0.025), tint * 0.25, tint, vec3(1.0, 0.86, 1.0));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
