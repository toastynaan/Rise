// The sheet of bright air that a swung sword leaves behind it. UV.x is its age,
// from 0 at the sword to 1, and UV.y runs from the point of the blade to its
// guard. Used by sword_ribbon.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/blade/shared/steel.gdshaderinc"

void fragment() {
	float age = UV.x;
	float bristle = paint_noise(vec2(UV.y * 16.0, age * 2.0 - TIME * 4.0)) * 0.6 + paint_noise(vec2(UV.y * 37.0, age * 3.0)) * 0.4;
	float room = pow(1.0 - age, 0.8) * (0.55 + 0.6 * bristle);
	float edge = min(UV.y, room - UV.y) * 0.8;
	edge = min(edge, (1.0 - age - 0.25 * bristle) * 0.6);
	float white = hard(0.0, room * 0.34 - UV.y);
	float grain = step(0.62, bristle);
	vec4 done = steel(edge, white, grain, 0.25 * (1.0 - age) * smoothstep(0.0, 0.03, UV.y));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
