// A blade of pale light: thin in the middle, bright along its edge. COLOR
// tints it. INSTANCE_CUSTOM x = strength (0 to 1). UV.x is 0 at the back of
// the blade and 1 at its edge. Used by HangingBlades and SpiritDance.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 pale : source_color = vec3(0.9, 1.0, 0.96);
uniform vec2 near_fade = vec2(1.0, 2.5);

varying flat float strength;

void vertex() {
	strength = INSTANCE_CUSTOM.x;
}

void fragment() {
	float x = clamp(UV.x, 0.0, 1.0);
	float near = smoothstep(near_fade.x, near_fade.y, length(VERTEX));
	vec3 color = mix(COLOR.rgb * 0.3, COLOR.rgb * 0.75, hard(0.12, x));
	color = mix(color, mix(COLOR.rgb, pale, 0.35), hard(0.45, x));
	color = mix(color, pale * 1.25, hard(0.78, x));
	float alpha = mix(0.78, 0.98, hard(0.45, x)) * near * clamp(strength * 1.3, 0.0, 1.0);
	vec4 done = vec4(color * alpha, alpha);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
