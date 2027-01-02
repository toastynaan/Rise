// A ribbon of water that runs in a circle, or the whole band. Smooth, with foam along
// its outer border. Made for the flat ring of water_swirl.gd: UV.x goes around once,
// UV.y goes across from the inside to the outside.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/water/shared/water.gdshaderinc"

instance uniform float radius = 1.0;
// How wide the band is, in meters.
instance uniform float wide = 0.5;
// Turns a second. Below 0 it runs the other way.
instance uniform float spin = 0.6;
// Above 0 it is this many ribbons with pointed ends, not a whole band.
instance uniform float ribbons = 0.0;
// 0 is whole, 1 is torn and gone.
instance uniform float torn = 0.0;
instance uniform float dark = 0.0;
instance uniform float seed = 0.0;

const float ROOM = 1.3;

void vertex() {
	float angle = UV.x * TAU;
	float out_by = radius + (UV.y - 0.5) * wide * ROOM;
	VERTEX = vec3(cos(angle) * out_by, 0.0, sin(angle) * out_by);
}

void fragment() {
	float way = spin < 0.0 ? -1.0 : 1.0;
	float moved = fract(UV.x * way - TIME * abs(spin) + seed);
	float across = (UV.y - 0.5) * ROOM;
	float mirrored = abs(moved - 0.5) * 2.0;
	float half_band = 0.44;
	if (ribbons > 0.0) {
		// Thin behind, full in front, round at its head.
		float along = fract(moved * ribbons) / 0.84;
		half_band *= along < 1.0 ? pow(along, 0.8) * sqrt(max(1.0 - pow(along, 9.0), 0.0)) : 0.0;
	}
	float meters = mirrored * PI * radius;
	float wave = paint_noise(vec2(meters * 1.6 / max(wide, 0.05), 2.0));
	float edge = (half_band - 0.05 + 0.08 * wave - abs(across)) * wide;
	float strand = paint_noise(vec2(meters * 1.2 / max(wide, 0.05), across * 5.0));
	edge = min(edge, (1.10 - torn * 1.3 - strand * (0.2 + 0.7 * torn)) * 0.5);
	float inside = hard(0.0, edge) * step(0.001, half_band);
	float round_at = clamp(across / max(half_band, 0.01), -1.0, 1.0);
	float light = 0.52 + 0.40 * round_at;
	vec3 tone = water_skin(vec2(meters, across * 1.3), light, seed, dark);
	float foam = 0.18 + 0.38 * paint_noise(vec2(meters * 2.4 / max(wide, 0.05), 9.0));
	float fleck = paint_noise(water_texel(vec2(meters, across * wide)) * 17.0);
	tone = mix(tone, water_foam(dark), smoothstep(0.0, 0.55, round_at - 1.0 + foam * 1.6 + (fleck - 0.5) * 1.1) * 0.8);
	ALBEDO = tone * inside;
	ALPHA = inside;
	PREMUL_ALPHA_FACTOR = 1.0;
}
