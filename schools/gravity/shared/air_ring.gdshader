// A ring of pushed air, on a flat square. Sharp outside, smeared inward, and torn. It
// ends by coming apart. See AirRings.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/gravity/shared/gravity.gdshaderinc"

// 0 when it opens, 1 when it is gone.
instance uniform float age = 0.0;
instance uniform float seed = 0.0;
instance uniform float strength = 1.0;

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	float far = length(place);
	float angle = atan(place.y, place.x);
	vec2 round_about = vec2(cos(angle), sin(angle));
	float torn = gravity_noise(round_about * 2.6 + seed * 7.0) * 0.65 + gravity_noise(round_about * 8.0 - seed * 3.0) * 0.35;
	float out_by = far - 0.9;
	float wide = mix(0.17, 0.05, age) * (0.5 + torn);
	float body = out_by > 0.0 ? smoothstep(0.03, 0.0, out_by) : exp(out_by / wide);
	float streak = gravity_noise(round_about * 15.0 + vec2(far * 3.0 - age * 4.0, seed));
	body *= mix(1.0, streak, 0.45 * smoothstep(0.0, -0.15, out_by));
	float kept = smoothstep(age * 1.25 - 0.22, age * 1.25 - 0.05, torn);
	vec4 done = gravity_heat(body) * kept * strength * 0.34 * smoothstep(0.8, 2.6, length(VERTEX));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
