// Cold light that rises out of the holes and the sunken stair: the caves are
// down there. It is a curtain that is brightest at its foot, in flat steps,
// with slow streaks. UV.y is 0 at its top and 1 at its foot. Visual only.
// Used by KingdomLook.make_cold_curtain().
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/flat_noise.gdshaderinc"

uniform vec3 cold_color : source_color = vec3(0.30, 0.92, 0.90);
uniform float strength = 0.55;

void fragment() {
	float streak = flat_noise(vec2(UV.x * 14.0 + TIME * 0.05, TIME * 0.12 + UV.y));
	float rise = pow(UV.y, 1.7) * mix(0.55, 1.0, streak);
	float steps = floor(rise * 6.0) / 6.0;
	ALBEDO = cold_color;
	ALPHA = mix(rise, steps, 0.35) * strength * smoothstep(1.5, 7.0, length(VERTEX));
}
