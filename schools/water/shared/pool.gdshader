// Shallow water on the ground: clear, rippled, with a coast of fine foam. A lane or a
// circle. It is projected onto the ground. See water_pool.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/water/shared/water.gdshaderinc"
#include "res://schools/water/shared/on_ground.gdshaderinc"

// Half its width and half its length, in meters.
instance uniform vec2 half_size = vec2(1.0, 1.0);
instance uniform float is_round = 0.0;
// Turns a second of a whirlpool. 0 for still water.
instance uniform float whirl = 0.0;
// 0 when it is poured, 1 when it has run off.
instance uniform float gone = 0.0;
instance uniform float own = 0.0;

// Half the height of the box. As in water_pool.gd.
const float DEEP = 1.2;

void fragment() {
	vec3 world;
	vec3 spot = get_spot(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX, world);
	if (!is_on_ground(spot, world, DEEP)) {
		discard;
	}
	vec2 place = spot.xz;
	float far = length(place);
	vec2 ring = place / max(far, 0.001);
	float coast = is_round > 0.5 ? paint_noise(ring * 1.7 + own * 9.0) * 0.6 + paint_noise(ring * 4.5 - own * 5.0) * 0.4 : paint_noise(place * 0.9 + own * 9.0) * 0.6 + paint_noise(place * 2.4) * 0.4;
	vec2 over = abs(place) - half_size + 0.5;
	float edge = is_round > 0.5 ? half_size.x - far : 0.5 - length(max(over, vec2(0.0)));
	float size = min(half_size.x, half_size.y);
	edge += (coast - 0.55) * min(size * 0.34, 0.7) - gone * size * 0.5;
	vec2 surf = is_round > 0.5 ? ring * size * 1.2 + place * 0.4 : place;
	vec3 foamed = water_foamed(edge, clamp(size * 0.09, 0.07, 0.17), surf + vec2(TIME * 0.12, 0.0));
	float inside = hard(0.0, foamed.x);
	vec2 flow = place;
	float spiral = 0.0;
	if (whirl != 0.0) {
		// Arms that wind toward the middle.
		float arm = atan(place.y, place.x) * 3.0 + log(max(far, 0.05)) * 4.2 + TIME * whirl * TAU * 3.0;
		float wave = sin(arm) * 0.5 + 0.5;
		float tear = paint_noise(vec2(far * 3.0 - TIME * 1.4, sin(arm * 0.333) * 2.0));
		spiral = smoothstep(0.62, 1.05, wave * (0.66 + 0.6 * tear)) * smoothstep(0.05, 0.3, far) * 0.7;
		flow = vec2(far * 1.4 + TIME * 1.2, sin(arm * 0.333) * 1.2);
	}
	float deep = smoothstep(-0.1, size * 0.8, edge);
	vec3 tone = water_skin(flow + vec2(TIME * 0.25, 0.0), mix(0.72, 0.42, deep), own, 0.0);
	float white = max(foamed.y * 0.75, spiral);
	tone = mix(tone, water_pale(0.0), foamed.z * 0.35);
	tone = mix(tone, water_foam(0.0) * WATER_SHINE, white);
	// The ground shows through. Foam covers it.
	float cover = inside * max(white, mix(0.45, 0.78, deep)) * (1.0 - smoothstep(0.7, 1.0, gone));
	// A soft light lies around the coast.
	float halo = exp(-max(-foamed.x, 0.0) * 9.0) * (1.0 - inside) * 0.10 * (1.0 - gone);
	ALBEDO = tone * cover + water_aqua(0.0) * halo;
	ALPHA = max(cover, halo * 0.45);
	PREMUL_ALPHA_FACTOR = 1.0;
}
