// Snow that the wind drives over the ground in long snakes. It is projected, so it
// follows hills. The mesh is a box that must not be scaled. The wind blows along -Z, or
// around the middle when the storm is closed. See snow_cloud.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"
#include "res://schools/water/shared/on_ground.gdshaderinc"

instance uniform float radius = 3.5;
instance uniform float strength = 0.0;
instance uniform float is_closed = 0.0;
instance uniform float is_red = 0.0;
instance uniform float own = 0.0;

const float DEEP = 1.4;

void fragment() {
	vec3 world;
	vec3 spot = get_spot(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX, world);
	if (!is_on_ground(spot, world, DEEP)) {
		discard;
	}
	float far = length(spot.xz) / radius;
	vec2 flow = vec2(spot.z * 0.34 + TIME * 3.0, spot.x * 2.1 + sin(spot.z * 0.9 + TIME * 1.5) * 0.35);
	if (is_closed > 0.5) {
		vec2 ring = turned(-TIME * 2.0) * spot.xz / max(far * radius, 0.01);
		flow = ring * 2.4 + vec2(far * radius * 2.0, 0.0);
	}
	float snakes = paint_noise(flow + own * 7.0) * 0.65 + paint_noise(flow * vec2(1.7, 2.6) + 31.0) * 0.35;
	float there = (1.0 - smoothstep(0.55, 1.0, far)) * strength;
	// The eye of a closed storm is calm.
	there *= mix(1.0, smoothstep(0.30, 0.52, far), is_closed);
	float heat = snakes + there * 0.30 - 0.78;
	float rime = there * 0.20;
	float snow = hard(0.0, heat) * step(0.01, there);
	vec3 pale = mix(vec3(0.62, 0.86, 1.0), vec3(0.55, 0.02, 0.05), is_red);
	vec3 white = mix(vec3(0.95, 0.99, 1.0), vec3(0.86, 0.10, 0.12), is_red);
	float cover = max(snow * 0.82, rime);
	ALBEDO = mix(pale, white, hard(0.07, heat)) * cover;
	ALPHA = cover;
	PREMUL_ALPHA_FACTOR = 1.0;
}
