shader_type spatial;
// A soft beam or trail on a cylinder: bright in the middle, gone at the
// outline, and fading toward one end.
// Used by ForceLook for trails and chains.
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.85, 0.72, 0.43, 1.0);
uniform float opacity = 1.0;
// 1 fades toward the end of the cylinder, 0 keeps it even.
uniform float taper = 1.0;
// How many pulses run along it.
uniform float pulses = 0.0;

void fragment() {
	float core = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	float along = mix(1.0, UV.y, taper);
	float beat = 1.0;
	if (pulses > 0.0) {
		beat = 0.55 + 0.45 * sin((UV.y * pulses - TIME * 3.0) * TAU);
	}
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.95, 0.85), core * 0.6);
	ALPHA = core * along * along * beat * opacity;
}
