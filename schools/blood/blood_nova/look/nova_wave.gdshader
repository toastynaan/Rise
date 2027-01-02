// The wave of a Blood Nova: a low wall of blood that runs outward in a ring. Its
// crest breaks up into fingers. Made for the band of nova_wave.gd: UV.x goes around
// once, UV.y is 0 at its foot and 1 at the top.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/blood/shared/blood.gdshaderinc"

uniform float radius = 1.0;
uniform float height = 0.9;
uniform float seed = 0.0;
// 0 is whole, 1 is torn and gone.
uniform float torn = 0.0;

void vertex() {
	float angle = UV.x * TAU;
	vec3 out_way = vec3(cos(angle), 0.0, sin(angle));
	// It leans outward and curls over at the top.
	float lean = UV.y * UV.y * 0.55 * height;
	VERTEX = out_way * (radius - 0.35 * height + lean) + vec3(0.0, UV.y * height, 0.0);
}

void fragment() {
	float angle = UV.x * TAU;
	vec2 around = vec2(cos(angle), sin(angle));
	float along = angle * radius;
	float crest = 0.34 + 0.34 * paint_noise(around * (1.0 + radius * 0.8) + seed + TIME);
	float fingers = smoothstep(0.5, 0.85, paint_noise(around * (2.5 + radius * 2.4) + seed * 2.0));
	crest += fingers * 0.42;
	float edge = (crest - UV.y) * height;
	edge = min(edge, UV.y * height + 0.05);
	edge = min(edge, (paint_noise(around * (1.5 + radius) * 2.0 + seed + UV.y) + 0.3 - torn * 1.4) * 0.35);
	float white = step(0.64, paint_noise(vec2(around.x * radius * 2.0 + around.y * 3.0, seed + 5.0))) * hard(0.0, 0.03 - abs(edge - 0.16));
	vec4 done = blood_flat(edge, vec2(UV.y * height * 1.5 - TIME * 2.0, along * 0.7), 0.05, white, 0.35 * (1.0 - torn));
	ALBEDO = done.rgb * mix(smoothstep(1.0, 0.85, UV.y), 1.0, done.a);
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
