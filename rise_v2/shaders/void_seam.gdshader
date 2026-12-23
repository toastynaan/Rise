shader_type spatial;
// A cut in space that lies along the floor: black inside, violet at both
// lips. `shut` runs from 0 to 1 as it closes like a zip, from one end to the
// other. Used by RiftSeam.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.72, 0.3, 1.0);
uniform float shut = 0.0;
uniform float fade = 1.0;

void fragment() {
	float along = UV.y;
	float across = abs(UV.x * 2.0 - 1.0);
	float ends = smoothstep(0.0, 0.08, along) * smoothstep(1.0, 0.92, along);
	float wave = 0.85 + 0.15 * sin(along * 34.0 + TIME * 5.0);
	float half_width = 0.55 * ends * wave * smoothstep(shut - 0.02, shut + 0.1, along);
	float inside = smoothstep(half_width, half_width - 0.05, across);
	float lip = smoothstep(0.16, 0.0, abs(across - half_width)) * ends;
	// Where it has shut only a thread of light is left.
	float thread = smoothstep(0.06, 0.0, across) * step(along, shut) * ends * (1.0 - shut * 0.6);
	float light = clamp(lip * smoothstep(0.02, 0.1, half_width) + thread, 0.0, 1.0);
	ALBEDO = mix(vec3(0.006, 0.0, 0.014), mix(tint, vec3(1.0, 0.86, 1.0), light * 0.4), light);
	ALPHA = clamp(max(inside * 0.9, light), 0.0, 1.0) * fade;
}
