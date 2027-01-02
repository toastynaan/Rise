// Shallow water on the ground: a lane or a round pool, with foam along its edge and
// streaks that run the way the water goes. Made for a flat square of 2 m.
// See water_current.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://schools/water/shared/water.gdshaderinc"

// Half its width and half its length, in meters.
instance uniform vec2 half_size = vec2(1.0, 1.0);
// 1: the water runs outward from the middle. 0: it runs along the lane.
instance uniform float is_round = 0.0;
// 0 when it is poured, 1 when it has run off.
instance uniform float gone = 0.0;
instance uniform float seed = 0.0;

void fragment() {
	vec2 place = (UV * 2.0 - 1.0) * half_size;
	float far = length(place);
	vec2 flow = is_round > 0.5 ? vec2(far - TIME * 2.4, atan(place.y, place.x) * 1.9) : vec2(-place.y - TIME * 4.0, place.x);
	vec2 over = abs(place) - half_size + 0.55;
	float box = 0.55 - length(max(over, vec2(0.0)));
	float edge = is_round > 0.5 ? half_size.x - far : box;
	float torn = paint_noise(place * 1.7 + seed * 9.0) * 0.6 + paint_noise(place * 4.3 - seed * 5.0) * 0.4;
	edge = min(edge - torn * 0.5, (1.15 - gone * 1.35 - torn) * 0.8);
	float streak = paint_noise(flow * vec2(0.6, 3.1) + seed) * 0.6 + paint_noise(flow * vec2(1.3, 7.0)) * 0.4;
	float line = hard(0.64, streak);
	float rim = hard(0.0, 0.07 - abs(edge - 0.05));
	float inside = hard(0.0, edge);
	// The ground shows through. Only the foam covers it.
	float cover = inside * max(max(rim, line) * 0.95, 0.5);
	vec3 tone = mix(water_deep(0.0) * 1.3, water_cyan(0.0), hard(0.5, streak) * 0.6);
	tone = mix(tone, water_pale(0.0), line);
	tone = mix(tone, water_foam(0.0), rim);
	ALBEDO = tone * cover;
	ALPHA = cover;
	PREMUL_ALPHA_FACTOR = 1.0;
}
