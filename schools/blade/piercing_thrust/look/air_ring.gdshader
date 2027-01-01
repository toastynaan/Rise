// A ring of air that a stab bursts through: thin, torn, and quickly wider. The
// node looks along its own Z. Used by thrust_look.gd on a square of 2 x 2 meters.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/blade/shared/steel.gdshaderinc"

// How old it is, from 0 to 1. Its full radius in meters. A number of its own.
instance uniform vec3 ring_now = vec3(0.5, 0.8, 0.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float angle = atan(p.y, p.x);
	float age = ring_now.x;
	float opened = 1.0 - pow(1.0 - age, 3.0);
	float middle = mix(0.15, 0.9, opened);
	float torn = paint_noise(vec2(cos(angle) * 2.6 + ring_now.z * 9.0, sin(angle) * 2.6 + age));
	float room = 0.13 * (1.0 - age) * (0.35 + 1.1 * torn) - smoothstep(0.35, 1.0, age) * 0.05;
	float edge = (room - abs(length(p) - middle)) * ring_now.y;
	float there = step(0.0, age) * step(age, 1.0);
	vec4 done = steel(mix(-1.0, edge, there), 1.0 - step(0.55, age), step(0.7, torn), 0.3 * (1.0 - age) * there);
	float rim = smoothstep(1.0, 0.93, length(p));
	ALBEDO = done.rgb * mix(rim, 1.0, done.a);
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
