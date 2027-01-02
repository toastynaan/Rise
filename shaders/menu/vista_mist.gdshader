// A bank of mist in the valley behind the main menu: round on top, thick below.
// On a wide upright quad. Used by Vista.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 mist_color : source_color = vec3(0.60, 0.72, 1.0);
uniform vec3 top_color : source_color = vec3(0.86, 0.92, 1.0);
uniform vec2 extent = vec2(200.0, 30.0);
uniform float luck = 0.0;
uniform float thickness : hint_range(0.0, 1.0) = 0.8;

void fragment() {
	vec2 at = vec2(UV.x * extent.x, (1.0 - UV.y) * extent.y) * 0.055 + luck;
	at.x += TIME * 0.012;
	float billow = 0.0;
	float share = 0.5;
	vec2 p = at;
	for (int n = 0; n < 4; n++) {
		billow += share * (1.0 - abs(paint_noise(p + vec2(0.0, TIME * 0.02)) * 2.0 - 1.0));
		p = p * 2.1 + 3.3;
		share *= 0.5;
	}
	float body = (billow - 0.45) * 0.9 + (0.66 - (1.0 - UV.y)) * 1.5;
	float cover = smoothstep(0.0, 0.34, body);
	ALBEDO = mix(top_color, mist_color, smoothstep(0.05, 0.50, body));
	ALPHA = cover * thickness * smoothstep(0.0, 0.10, UV.x) * smoothstep(0.0, 0.10, 1.0 - UV.x);
}
