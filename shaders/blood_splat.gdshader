// A blood splat on the floor, dark at its border and wet in its middle. Used by BloodSplats.
//
// The shape is a ragged blob drawn from noise, so no texture is needed.
// INSTANCE_CUSTOM.x is a random seed that makes every splat different. The
// other three are a colour for what does not bleed red. All 0 is blood.
// It is solid and has no shine. Grass that shows through, or a warm sun on
// it, turns blood orange.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 blood_color : source_color = vec3(0.24, 0.016, 0.014);

varying flat float seed;
varying flat vec3 pigment;

void vertex() {
	seed = INSTANCE_CUSTOM.x * 50.0;
	pigment = INSTANCE_CUSTOM.yzw;
	if (pigment.r + pigment.g + pigment.b <= 0.0) {
		pigment = blood_color;
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	vec2 around = normalize(p + vec2(0.0001));
	// The edge wobbles in and out around the blob.
	float edge = 0.42 + 0.3 * paint_noise(around * 1.7 + seed) + 0.18 * paint_noise(around * 5.0 + seed * 1.3);
	float blob = edge - radius;
	// A few small drops outside the main blob.
	float drops = min(paint_noise(p * 6.0 + seed) - 0.8, 0.95 - radius);
	float inside = max(blob, drops);
	float wet = paint_noise(p * vec2(2.2, 4.2) + seed);
	float tone = mix(0.45, 0.95, smoothstep(0.0, 0.16, inside));
	tone = mix(tone, 1.35, smoothstep(0.5, 0.85, wet) * smoothstep(0.08, 0.3, inside));
	ALBEDO = pigment * tone;
	ROUGHNESS = 1.0;
	ALPHA = hard(0.0, inside) * 0.92;
}
