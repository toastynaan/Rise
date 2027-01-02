shader_type spatial;
// A pool of blood seen from above, on a flat square from -1 to 1. Its border creeps
// in and out dark along its edge, black swirls turn on it, and a little light lies on
// its waves. Used by BloodPoolZone and by two Fusions.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://schools/blood/shared/blood.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.20, 0.010, 0.014);
uniform vec3 bright : source_color = vec3(0.42, 0.026, 0.026);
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
	vec3 hot = bright * 1.5 + vec3(0.06, 0.0, 0.0);
	vec3 tone = mix(bright, deep, melt(0.5, here));
	tone = mix(tone, deep * 0.25, melt(0.68, here));
	// Light on the waves: a soft line beside a dark shape, and a wet gleam here and there.
	tone = mix(tone, hot, smoothstep(0.38, 0.46, here) * (1.0 - smoothstep(0.48, 0.56, here)) * 0.6);
	float windows = paint_noise(p * vec2(5.0, 9.0) + vec2(-TIME * 0.35, TIME * 0.12));
	tone = mix(tone, BLOOD_WHITE, smoothstep(0.80, 0.98, windows) * smoothstep(0.2, 0.4, here) * 0.4);
	float edge = border - away;
	tone *= mix(0.45, 1.0, smoothstep(0.0, 0.12, edge));
	float alpha = hard(0.0, edge) * hard(0.02, opacity);
	ALBEDO = tone * alpha;
	ALPHA = alpha;
	PREMUL_ALPHA_FACTOR = 1.0;
}
