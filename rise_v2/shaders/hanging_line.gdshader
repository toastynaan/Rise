// A cut that hangs in the air and heats up: a thin core with a soft glow.
// Used by HangingLinesView and HorizonBlade. UV.y runs along the piece, UV.x
// across it.
//
// Per piece: INSTANCE_CUSTOM x = heat (0 red to 1 white), y = opacity,
//            z = seed, w = length in meters.
//            COLOR r, g = 1 where the piece starts or ends in a point.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 cold_color : source_color = vec3(0.9, 0.12, 0.02);
uniform vec3 hot_color : source_color = vec3(1.0, 0.45, 0.08);
uniform vec3 core_color : source_color = vec3(1.0, 0.85, 0.55);

varying flat vec4 state;
varying flat vec2 ends;

float hash(float n) {
	return fract(sin(n * 78.233) * 43758.5453);
}

float noise(float x) {
	float f = fract(x);
	return mix(hash(floor(x)), hash(floor(x) + 1.0), f * f * (3.0 - 2.0 * f));
}

void vertex() {
	state = INSTANCE_CUSTOM;
	ends = COLOR.rg;
}

void fragment() {
	float heat = state.x;
	float meters = UV.y * state.w;
	float taper = mix(1.0, smoothstep(0.0, 0.9, meters), ends.x) * mix(1.0, smoothstep(0.0, 0.9, state.w - meters), ends.y);
	float across = abs(UV.x - 0.5) * 2.0;
	float shimmer = 0.7 + 0.6 * noise(meters * 3.0 + state.z * 40.0 - TIME * 7.0);
	// It beats, and swells just before the flash.
	float beat = 1.0 + 0.12 * sin(TIME * 9.0) + 0.6 * smoothstep(0.8, 1.0, heat);
	float width = (0.16 + 0.3 * heat * heat) * taper * shimmer * beat + 0.001;
	float glow = (1.0 - across / width) * (0.7 + 0.65 * heat);
	glow -= (1.0 - state.y) * 0.9 + (1.0 - smoothstep(1.5, 5.0, -VERTEX.z)) * 0.5;
	vec3 deep = mix(cold_color * 0.6, cold_color, heat);
	vec4 done = paint(glow, cold_color * 0.16, deep, mix(cold_color, hot_color, 0.4 + 0.6 * heat), core_color * (0.9 + 0.5 * heat));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
