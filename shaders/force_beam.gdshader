shader_type spatial;
// A soft beam or trail on a cylinder: bright in the middle, gone at the
// outline, and fading toward one end.
// Used by ForceLook for trails and chains.
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.455, 0.518, 1.0, 1.0);
uniform float opacity = 1.0;
// 1 fades toward the end of the cylinder, 0 keeps it even.
uniform float taper = 1.0;
// How many pulses run along it.
uniform float pulses = 0.0;

// 0 at one end of the cylinder and 1 at the other. Its height is 1.
varying float run;

void vertex() {
	run = clamp(VERTEX.y + 0.5, 0.0, 1.0);
}

void fragment() {
	float middle = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float along = mix(1.0, UV.y, taper);
	float beat = 1.0;
	if (pulses > 0.0) {
		beat = 0.72 + 0.28 * sin((UV.y * pulses - TIME * 3.0) * TAU);
	}
	// It thins out toward its end and as it fades, in place of turning clear.
	float heat = 1.25 - (1.0 - middle) / max(along * beat * mix(0.25, 1.0, opacity), 0.02) * 1.15;
	heat = min(heat, 0.35 + along * 0.8);
	// A wide one is a bundle of brush strokes with torn ends, not a pipe.
	float strand = paint_noise(vec2(UV.x * 22.0, run * 2.2 - TIME * 5.0)) * 0.6 + paint_noise(vec2(UV.x * 47.0, run * 1.3 - TIME * 3.0)) * 0.4;
	float open_end = min(run, 1.0 - run) / (0.06 + 0.3 * strand);
	heat -= (0.62 - strand) * 0.9 + (1.0 - min(open_end, 1.0)) * 0.9;
	heat *= step(0.02, opacity);
	vec4 done = paint(heat, tint.rgb * 0.12, tint.rgb * 0.5, tint.rgb, mix(tint.rgb, vec3(1.0, 0.97, 0.88), 0.8) * 1.2);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
