// A band of water that runs in a circle, with pointed flicks torn off along both of
// its borders. Made for the flat ring of water_swirl.gd: UV.x goes around once, UV.y
// goes across from the inside to the outside.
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
// How high its middle stands over its borders, in meters.
instance uniform float swell = 0.0;

const float ROOM = 1.7;

void vertex() {
	float angle = UV.x * TAU;
	float out_by = radius + (UV.y - 0.5) * wide * ROOM;
	VERTEX = vec3(cos(angle) * out_by, sin(UV.y * PI) * swell, sin(angle) * out_by);
}

void fragment() {
	float way = spin < 0.0 ? -1.0 : 1.0;
	float turn = UV.x * way;
	float moved = turn - TIME * abs(spin) + seed;
	float length_around = TAU * radius / max(wide, 0.01);
	float across = (UV.y - 0.5) * ROOM;
	// A whole number of flicks fits around it, or there would be a seam.
	float many = max(round(length_around / 1.9), 2.0);
	float half_band = 0.40;
	if (ribbons > 0.0) {
		float along = fract(moved * ribbons);
		half_band *= pow(sin(clamp(along / 0.86, 0.0, 1.0) * PI), 0.7);
	}
	float outer = half_band + 0.42 * half_band * 2.0 * water_flick(moved * many, 1.0 + floor(seed * 9.0)) - 0.10 * half_band;
	float inner = half_band + 0.36 * half_band * 2.0 * water_flick(moved * (many + 1.0) + 0.4, 5.0) - 0.10 * half_band;
	float edge = min(outer - across, across + inner);
	vec2 circle = vec2(cos(moved * TAU), sin(moved * TAU)) * length_around * 0.16;
	// Long slits that wind outward along the stream.
	float lane = across * 5.0 + sin(moved * TAU * 2.0) * 0.8;
	float slit = paint_noise(vec2(circle.x + lane * 0.3, circle.y * 1.0 + lane)) * 0.7 + paint_noise(circle * 2.3 + lane * 1.7) * 0.3;
	edge = min(edge, (0.74 - slit) * 0.55);
	edge = min(edge, 0.5 - torn * 0.95 + (slit - 0.5) * 0.9 * torn);
	float inside = hard(0.0, edge);
	vec3 tone = mix(water_cyan(dark), water_blue(dark), hard(0.13, edge + (slit - 0.5) * 0.1));
	tone = mix(tone, water_violet(dark), hard(0.23, edge + (slit - 0.5) * 0.24));
	tone = mix(water_pale(dark), tone, hard(0.075, edge));
	tone = mix(water_foam(dark) * WATER_SHINE, tone, hard(0.042, edge));
	float cover = inside * 0.97;
	ALBEDO = tone * cover;
	ALPHA = cover;
	PREMUL_ALPHA_FACTOR = 1.0;
}
