// The tail of a Force Push, on a cone: streaks of light that run back and thin out.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/gravity/shared/gravity.gdshaderinc"

void fragment() {
	// 0 at its tip, 1 at the ball.
	float near = UV.y;
	float angle = UV.x * TAU;
	vec2 round_about = vec2(cos(angle), sin(angle));
	float streak = gravity_noise(round_about * 3.2 + vec2(near * 1.5 + TIME * 7.0, 0.0)) * 0.6 + gravity_noise(round_about * 7.0 + vec2(near * 2.5 + TIME * 11.0, 4.0)) * 0.4;
	float soft = smoothstep(0.0, 0.5, abs(dot(normalize(NORMAL), VIEW)));
	float heat = smoothstep(0.28, 0.85, streak + near * 0.4) * near * 1.3;
	vec4 done = gravity_heat(clamp(heat, 0.0, 1.0)) * soft * smoothstep(0.0, 0.25, near);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
