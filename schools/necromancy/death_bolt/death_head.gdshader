// The head of a Death Bolt: a black core inside a green flame that is torn backward.
// On a ball of radius 1 that flies along -Z.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://schools/necromancy/shared/soul_fire.gdshaderinc"

varying vec3 rest;

void vertex() {
	float around = atan(VERTEX.y, VERTEX.x) / TAU;
	float back = smoothstep(-0.2, 1.0, VERTEX.z);
	// Seven tongues, each as long as it likes, that jump about.
	float tongue = soul_zigzag(around * 7.0 + TIME * 1.7);
	float own = paint_hash(vec2(floor(around * 7.0 + TIME * 1.7), 3.0));
	rest = VERTEX;
	VERTEX.z += back * (0.5 + tongue * (0.8 + own * 1.6));
	VERTEX.xy *= mix(1.0, 0.35 + 0.5 * (1.0 - tongue), back);
}

void fragment() {
	float away = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float crack = abs(rest.y + (soul_zigzag(rest.x * 1.7 + rest.z + TIME * 3.0) - 0.5) * 0.9);
	vec3 tone = mix(SOUL_BLACK, SOUL_GREEN, hard(0.42, away));
	tone = mix(tone, SOUL_HOT * 1.15, hard(0.62, away));
	tone = mix(tone, SOUL_GREEN, 1.0 - hard(0.13, crack));
	tone = mix(tone, SOUL_HOT * 1.15, 1.0 - hard(0.05, crack));
	ALBEDO = mix(tone, SOUL_GREEN, hard(0.75, rest.z)) * soul_light();
}
