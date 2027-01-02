// The ball of a Force Push: clear as glass, with a white edge and threads of light
// that turn inside it.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/gravity/shared/gravity.gdshaderinc"

// How bright the threads inside are. Less lets one see who is in it.
uniform float threads = 0.72;
uniform float fill = 0.28;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float rim = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float turn = atan(local.y, local.x) + TIME * 9.0;
	vec2 round_about = vec2(cos(turn), sin(turn));
	float thread = abs(gravity_noise(round_about * 2.4 + local.z * 2.5) - 0.5) * 2.0;
	float heat = smoothstep(0.3, 0.0, thread) * threads + smoothstep(0.4, 0.85, rim);
	vec4 done = gravity_over(vec4(0.0), GRAVITY_DEEP, fill);
	vec4 light = gravity_heat(clamp(heat, 0.0, 1.0));
	done = light + done * (1.0 - light.a);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
