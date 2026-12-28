// A solid thing made of light, such as the seed of a bolt or the rim of a
// disc: a bright middle, a band of colour and an ink edge. `power` lights it
// up and lets it burn down. Below 0.2 it is only a thin veil. Used by
// ForceLook.glow().
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 ink : source_color = vec3(0.23, 0.13, 0.02);
uniform vec3 deep : source_color = vec3(0.7, 0.45, 0.1);
uniform vec3 mid : source_color = vec3(0.95, 0.75, 0.28);
uniform vec3 core : source_color = vec3(1.0, 0.95, 0.78);
uniform float power = 1.0;

void fragment() {
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float heat = (0.12 + facing * 1.05) * smoothstep(0.1, 0.85, power) * (0.72 + 0.38 * power);
	vec4 done = paint(heat, ink, deep, mid, core * 1.2);
	float veil = clamp(power, 0.0, 1.0) * 0.6;
	done += vec4(mid * veil, veil) * (1.0 - done.a) * step(power, 0.2);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
