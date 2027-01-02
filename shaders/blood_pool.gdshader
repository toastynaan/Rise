shader_type spatial;
// A pool of blood seen from above, on a flat square from -1 to 1. Its border creeps
// in and out with a hot band along it, black swirls turn on it, and light lies in
// hard white shapes on its waves. Used by BloodPoolZone and by two Fusions.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://schools/blood/shared/blood.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.33, 0.0, 0.03);
uniform vec3 bright : source_color = vec3(0.67, 0.02, 0.05);
uniform float opacity = 1.0;
// Above 0 the surface turns in toward the middle, like a drain.
uniform float churn = 0.0;
// How far the pool has come over the ground, in its own lengths. Its waves stay where
// they are in the world while its border moves on.
uniform vec2 drift = vec2(0.0);
// Which way it runs, and how hard. It piles up in front and is drawn out behind.
uniform vec2 pull = vec2(0.0);

float swirls(vec2 p) {
	vec2 bent = p + 0.35 * vec2(paint_noise(p * 2.0 + TIME * 0.2), paint_noise(p * 2.0 + 9.0 - TIME * 0.17));
	return paint_noise(bent * vec2(2.4, 6.0) + vec2(TIME * 0.25, 0.0)) * 0.68 + paint_noise(bent * vec2(7.0, 15.0) - TIME * 0.3) * 0.32;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float away = length(p);
	vec2 around = normalize(p + vec2(0.0001));
	float border = 0.84 + 0.11 * paint_noise(around * 2.6 + TIME * 0.25 + drift * 0.7) + 0.06 * paint_noise(around * 8.0 - TIME * 0.4 + drift * 1.6);
	border *= 1.0 - dot(around, pull);
	// It dries up from its border.
	border *= mix(0.35, 1.0, clamp(opacity, 0.0, 1.0));
	float turn = churn * (1.0 - away) * 3.0 + churn * TIME * 0.8;
	p = turned(turn) * p + drift;
	float here = swirls(p);
	float rings = 0.5 + 0.5 * sin(away * 26.0 + TIME * 3.0 + here * 6.0);
	here += (rings - 0.5) * churn * 0.3;
	vec3 hot = bright * 1.6 + vec3(0.35, 0.0, 0.0);
	vec3 tone = mix(bright, deep, hard(0.5, here));
	tone = mix(tone, deep * 0.12, hard(0.64, here));
	// Light on the waves: a thin hot line beside a black shape, a white window here
	// and there.
	tone = mix(tone, hot, hard(0.465, here) * (1.0 - hard(0.497, here)));
	float windows = paint_noise(p * vec2(5.0, 9.0) + vec2(-TIME * 0.35, TIME * 0.12));
	tone = mix(tone, BLOOD_WHITE * 1.2, hard(0.86, windows) * hard(0.3, here));
	float edge = border - away;
	float jump = step(0.55, paint_noise(around * 3.0 + 4.0));
	tone = mix(tone, hot * 1.25, hard(0.0, 0.016 - abs(edge - mix(0.045, 0.085, jump))));
	tone = mix(deep * 0.1, tone, hard(0.02, edge));
	float alpha = hard(0.0, edge) * hard(0.02, opacity);
	ALBEDO = tone * alpha;
	ALPHA = alpha;
	PREMUL_ALPHA_FACTOR = 1.0;
}
