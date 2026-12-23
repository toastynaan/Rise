shader_type spatial;
// The low fence of a Sealed Cell: thin upright bars of violet light that
// fade toward the top. Used by RiftCell.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.72, 0.3, 1.0);

void fragment() {
	float up = 1.0 - UV.y * 1.0;
	float bar = abs(fract(UV.x * 36.0) - 0.5) * 2.0;
	float line = smoothstep(0.86, 1.0, bar);
	float foot = smoothstep(0.35, 0.0, up);
	ALBEDO = tint;
	ALPHA = clamp(line * (1.0 - up) * 0.7 + foot * 0.22, 0.0, 1.0);
}
