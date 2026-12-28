shader_type spatial;
// A pool of blood seen from above, on a flat square from -1 to 1. Its edge
// creeps in and out and slow waves run over it.
// Used by CrimsonPoolZone.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.42, 0.0, 0.035);
uniform vec3 bright : source_color = vec3(0.8, 0.03, 0.08);
uniform float opacity = 1.0;
// Above 0 the surface turns in toward the middle, like a drain.
uniform float churn = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

float height(vec2 p) {
	return noise(p * 5.0 + vec2(TIME * 0.5, -TIME * 0.35)) * 0.65 + noise(p * 12.0 - vec2(TIME * 0.7, TIME * 0.3)) * 0.35;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	vec2 around = normalize(p + vec2(0.0001));
	float edge = 0.86 + 0.12 * noise(around * 2.6 + TIME * 0.25) - 0.05 * noise(around * 9.0 - TIME * 0.4);
	// It dries up from its edge.
	edge *= mix(0.35, 1.0, clamp(opacity, 0.0, 1.0));
	float turn = churn * (1.0 - radius) * 3.0 + churn * TIME * 0.8;
	p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	float here = height(p);
	float rings = 0.5 + 0.5 * sin(radius * 26.0 + TIME * 3.0 + here * 6.0);
	float wave = here + (rings - 0.5) * churn * 0.35;
	// Flat red, darker in its folds, with a wet glint on the crests and along
	// the lip that turns to the light.
	vec3 color = mix(deep * 0.45, deep, hard(0.36, wave));
	color = mix(color, bright, hard(0.55, wave));
	float glint = hard(0.71, wave) * hard(0.35, noise(p * 7.0 - TIME * 0.2));
	float lip = hard(edge - 0.1, radius) * (1.0 - hard(edge - 0.055, radius)) * hard(0.0, around.x * -0.6 - around.y);
	color = mix(color, mix(bright, vec3(1.0, 0.75, 0.7), 0.55) * 1.2, max(glint, lip));
	color = mix(color, deep * 0.16, hard(edge - 0.04, radius));
	float alpha = (1.0 - hard(edge, radius)) * hard(0.02, opacity) * 0.96;
	ALBEDO = color * alpha;
	ALPHA = alpha;
	PREMUL_ALPHA_FACTOR = 1.0;
}
