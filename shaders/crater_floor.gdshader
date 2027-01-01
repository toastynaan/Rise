// The torn bottom of a crater on a flat square: dark earth in two tones that
// falls away toward the middle, with cracks that glow gold and then go dark.
// Used by CraterMark.
shader_type spatial;
render_mode blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 rim_earth : source_color = vec3(0.3, 0.21, 0.15);
uniform vec3 earth : source_color = vec3(0.13, 0.09, 0.08);
uniform vec3 depth : source_color = vec3(0.035, 0.028, 0.04);
uniform vec3 mid : source_color = vec3(0.98, 0.78, 0.3);
// How much light is left in the cracks, from 1 to 0.
uniform float ember = 1.0;
uniform float seed = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float torn = paint_noise(vec2(a * 3.2, seed)) * 0.6 + paint_noise(vec2(a * 9.0, seed + 4.0)) * 0.4;
	float inside = 0.74 + 0.24 * torn - r;
	float step_down = inside + (torn - 0.5) * 0.12;
	vec3 ground = mix(rim_earth, earth, hard(0.1, step_down));
	ground = mix(ground, depth, hard(0.3, step_down));
	// Seven cracks run from the middle to the rim.
	float lane = (a / TAU + 0.5) * 7.0;
	float own = paint_hash(vec2(floor(lane), seed));
	float bend = (paint_noise(vec2(r * 7.0, own * 30.0)) - 0.5) * 0.5;
	float aside = abs(fract(lane) - 0.5 + bend) * r;
	float crack = hard(0.0, 0.045 * (1.0 - r / (0.65 + 0.3 * own)) - aside);
	float cover = hard(0.0, inside);
	ALBEDO = ground * (1.0 - crack * 0.6) * cover;
	EMISSION = mid * crack * hard(1.0 - ember, 1.0 - r) * cover * 1.2;
	ALPHA = cover;
	PREMUL_ALPHA_FACTOR = 1.0;
}
