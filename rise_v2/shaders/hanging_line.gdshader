// A cut that hangs in the air and heats up: a thin core with a soft glow.
// Used by HangingLinesView and HorizonBlade. UV.y runs along the piece, UV.x
// across it.
//
// Per piece: INSTANCE_CUSTOM x = heat (0 red to 1 white), y = opacity,
//            z = seed, w = length in meters.
//            COLOR r, g = 1 where the piece starts or ends in a point.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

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
	float shimmer = 0.75 + 0.5 * noise(meters * 3.0 + state.z * 40.0 - TIME * 7.0);
	// It beats, and flares up just before the flash.
	float beat = 0.85 + 0.15 * sin(TIME * 9.0) + 0.35 * smoothstep(0.8, 1.0, heat);
	float width = (0.05 + 0.09 * heat * heat) * taper * shimmer + 0.001;
	float core = 1.0 - smoothstep(width * 0.5, width, across);
	float glow = exp(-across * (6.0 - 2.5 * heat)) * (1.0 - across) * taper * shimmer;
	vec3 outer = mix(cold_color, hot_color, heat);
	vec3 inner = mix(hot_color, core_color, smoothstep(0.1, 0.9, heat));
	ALBEDO = (outer * glow * (0.35 + 0.45 * heat) + inner * core) * beat * state.y * mix(0.35, 1.0, smoothstep(1.5, 6.0, -VERTEX.z));
}
