shader_type spatial;
// A cut in space that lies along the floor: black inside, violet at both
// lips. `shut` runs from 0 to 1 as it closes like a zip, from one end to the
// other. Used by RiftSeam.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.72, 0.3, 1.0);
uniform float shut = 0.0;
uniform float fade = 1.0;

void fragment() {
	float along = UV.y;
	float across = abs(UV.x * 2.0 - 1.0);
	float ends = smoothstep(0.0, 0.08, along) * smoothstep(1.0, 0.92, along);
	float torn = paint_noise(vec2(along * 26.0, step(0.5, UV.x) * 7.0)) * 0.3 + 0.8;
	float half_width = 0.6 * ends * torn * smoothstep(shut - 0.02, shut + 0.1, along);
	float inside = hard(0.0, half_width - across);
	float lip = (1.15 - abs(across - half_width) / 0.2) * smoothstep(0.02, 0.1, half_width);
	// Where it has shut only a thread of light is left.
	float thread = (1.1 - across / 0.13) * step(along, shut) * ends * (1.0 - shut * 0.6);
	float heat = max(lip, thread) * ends - (1.0 - fade) * 0.9;
	vec4 light = paint(heat, vec3(0.012, 0.0, 0.03), tint * 0.32, tint, vec3(1.0, 0.86, 1.0) * 1.2);
	float dark = inside * 0.94 * fade;
	vec4 done = light + vec4(vec3(0.006, 0.0, 0.014) * dark, dark) * (1.0 - light.a);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
