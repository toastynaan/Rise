// The heart of a Force Crush, on a ball: a black hole with a thin white ring around it,
// and blue light that turns as it is swallowed.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/gravity/shared/gravity.gdshaderinc"

// How far out the black reaches, and the ring around it.
uniform float hole = 0.56;

void fragment() {
	vec3 facing = normalize(NORMAL);
	float front = clamp(dot(facing, VIEW), 0.0, 1.0);
	float far = sqrt(1.0 - front * front);
	float angle = atan(facing.y, facing.x);
	float turn = angle + TIME * 2.4 + far * 3.0;
	vec2 round_about = vec2(cos(turn), sin(turn));
	float cloud = gravity_noise(round_about * 2.2 + far * 2.0) * 0.6 + gravity_noise(round_about * 6.0 - far * 5.0) * 0.4;
	float out_by = far - hole;
	float halo = out_by > 0.0 ? exp(-out_by * 5.5) * (0.45 + 0.75 * cloud) * smoothstep(1.0, 0.82, far) : 0.0;
	float ring = exp(-out_by * out_by / 0.0011);
	vec4 done = gravity_heat(clamp(halo, 0.0, 0.92));
	done = gravity_over(done, GRAVITY_DARK, smoothstep(0.015, -0.03, out_by));
	done = gravity_over(done, GRAVITY_CORE * 2.0, ring * (0.7 + 0.3 * cloud));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
