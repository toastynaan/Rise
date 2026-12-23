// A blade of pale light: thin in the middle, bright along its edge. COLOR
// tints it. INSTANCE_CUSTOM x = strength (0 to 1). UV.x is 0 at the back of
// the blade and 1 at its edge. Used by HangingBlades and SpiritDance.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 pale : source_color = vec3(0.9, 1.0, 0.96);
uniform vec2 near_fade = vec2(1.0, 2.5);

varying flat float strength;

void vertex() {
	strength = INSTANCE_CUSTOM.x;
}

void fragment() {
	float edge = pow(clamp(UV.x, 0.0, 1.0), 2.5);
	float near = smoothstep(near_fade.x, near_fade.y, length(VERTEX));
	ALBEDO = mix(COLOR.rgb, pale, edge * 0.4);
	ALPHA = mix(0.5, 0.95, edge) * strength * near;
}
