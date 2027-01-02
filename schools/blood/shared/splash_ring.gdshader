// A sheet of blood that runs outward over the floor: a ring with fingers that tear
// off. On a flat square from -1 to 1. Used by BloodFx.ring().
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/blood/shared/blood.gdshaderinc"

// 0 to 1.
uniform float progress = 0.0;
// In meters.
uniform float radius = 1.0;
uniform float seed = 0.0;

void fragment() {
	vec2 at = (UV * 2.0 - 1.0) * radius * 1.07;
	float away = length(at);
	float angle = atan(at.y, at.x);
	vec2 around = vec2(cos(angle), sin(angle));
	float fingers = paint_noise(around * 2.2 + seed) * 0.5 + paint_noise(around * 6.0 * max(radius * 0.5, 1.0) + seed * 2.0) * 0.5;
	float out_edge = radius * mix(0.25, 1.0, progress) * (0.80 + 0.2 * smoothstep(0.35, 0.8, fingers));
	// The ring gets thin as it runs, and tears where there is least of it.
	float thick = radius * mix(0.5, 0.06, sqrt(progress)) * (0.55 + 0.9 * fingers) + 0.05 * (1.0 - progress);
	float edge = min(out_edge - away, away - (out_edge - thick));
	edge = min(edge, (fingers + 0.5 - progress * progress * 1.35) * 0.3);
	float white = step(0.72, paint_noise(vec2(angle * 3.0 + seed, 4.0))) * hard(0.0, 0.03 - abs(edge - 0.07));
	vec4 done = blood_flat(edge, vec2(angle * away * 0.6, away), 0.035, white, 0.25 * (1.0 - progress));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
