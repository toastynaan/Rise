// Small currents that crawl over a body, drawn on a tube around it. Used by
// ShockView and LightningBody.
// INSTANCE_CUSTOM  x = seed, y = strength (0 to 1), z = 1 for a numb body:
//                  colder, thicker and restless
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 warm : source_color = vec3(1.0, 0.86, 0.3);
uniform vec3 cold : source_color = vec3(0.5, 0.72, 1.0);

varying flat vec4 custom;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	custom = INSTANCE_CUSTOM;
}

// Distance to a zigzag that climbs the tube.
float zigzag(vec2 uv, float lane, float beat) {
	float rows = 9.0;
	float place = uv.y * rows;
	float row = floor(place);
	float x = mix(hash(vec2(row, beat + lane)), hash(vec2(row + 1.0, beat + lane)), place - row);
	x = fract(x * 0.45 + lane * 0.37 + beat * 0.13);
	float away = abs(fract(uv.x - x + 0.5) - 0.5);
	return away;
}

void fragment() {
	float beat = floor(TIME * (6.0 + custom.z * 7.0) + custom.x * 9.0);
	float heat = 0.0;
	for (int n = 0; n < 3; n++) {
		float lane = float(n) + custom.x * 7.0;
		// Each current shows only part of the time, on part of the body.
		float is_on = step(hash(vec2(beat * 0.5, lane)), 0.4 + custom.z * 0.5);
		float low = hash(vec2(beat, lane + 3.0)) * 0.6;
		float window = smoothstep(low, low + 0.1, UV.y) * (1.0 - smoothstep(low + 0.35, low + 0.5, UV.y));
		window = mix(window, 1.0, custom.z * 0.6);
		float away = zigzag(UV, lane, beat);
		heat = max(heat, is_on * window * (1.2 - away / 0.028));
	}
	heat *= smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.9, UV.y);
	heat -= (1.0 - custom.y) * 0.7;
	vec3 glow = mix(warm, cold, custom.z);
	vec4 done = paint(heat, vec3(0.03, 0.02, 0.15), vec3(0.16, 0.13, 0.85), glow, vec3(1.0, 1.0, 0.92) * 1.3);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
