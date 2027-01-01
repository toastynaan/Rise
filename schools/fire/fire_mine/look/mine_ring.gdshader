// The thin ring around a Fire Mine: step over it and the mine goes off. Used by
// mine_look.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D flame_noise : repeat_enable, filter_linear_mipmap;
uniform vec3 ring_color : source_color = vec3(1.0, 0.36, 0.03);
instance uniform float heat = 0.0;
instance uniform float own = 0.0;

void fragment() {
	vec2 spot = UV * 2.0 - 1.0;
	float out_by = length(spot);
	float angle = atan(spot.y, spot.x) / TAU;
	float rough = texture(flame_noise, vec2(angle * 2.0 + own, TIME * 0.25)).b;
	float line = 1.0 - smoothstep(0.02, 0.06, abs(out_by - 0.92 + (rough - 0.5) * 0.06));
	float shown = line * smoothstep(0.3, 0.5, rough) * mix(0.75, 1.0, heat);
	ALBEDO = ring_color * mix(1.2, 1.9, heat) * shown;
	ALPHA = shown;
	PREMUL_ALPHA_FACTOR = 1.0;
}
