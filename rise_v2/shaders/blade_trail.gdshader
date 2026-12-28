// The stroke a circling blade leaves behind it, on a flat ribbon. UV.x runs
// from the outside of the circle to the inside, UV.y from the blade to the end of
// the trail. Used by OrbitBlade.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 ink : source_color = vec3(0.1, 0.14, 0.27);
uniform vec3 deep : source_color = vec3(0.35, 0.47, 0.75);
uniform vec3 mid : source_color = vec3(0.77, 0.85, 1.0);
uniform vec3 core : source_color = vec3(1.0);

void fragment() {
	float bristle = paint_noise(vec2(UV.x * 14.0, UV.y * 2.0 + TIME * 6.0)) * 0.6 + paint_noise(vec2(UV.x * 34.0, UV.y * 3.0 + TIME * 9.0)) * 0.4;
	float room = (1.0 - UV.y) * (0.5 + 0.7 * bristle);
	float inward = UV.x / max(room, 0.001);
	float heat = min(inward * 7.0, 1.25 - inward) - UV.y * 0.55 * (0.4 + bristle);
	vec4 done = paint(heat, ink, deep, mid, core * 1.2);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
