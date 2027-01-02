// Small currents that crawl over a body, drawn on a tube around it. Used by
// ShockView and LightningBody.
// INSTANCE_CUSTOM  x = seed, y = strength (0 to 1), z = 1 for a numb body:
//                  colder, thicker and restless, w = 1 for one in a steady
//                  current: lit all over, in a soft blue haze
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/lightning/shared/electric.gdshaderinc"

uniform vec3 warm : source_color = vec3(0.25, 0.64, 1.0);
uniform vec3 cold : source_color = vec3(0.5, 0.82, 1.0);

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
	// Fine kinks on top of the long ones.
	float kink = uv.y * rows * 5.0;
	float corner = floor(kink);
	x += (mix(hash(vec2(corner, lane + 11.0 + beat)), hash(vec2(corner + 1.0, lane + 11.0 + beat)), kink - corner) - 0.5) * 0.13;
	x = fract(x * 0.45 + lane * 0.37 + beat * 0.13);
	float away = abs(fract(uv.x - x + 0.5) - 0.5);
	return away;
}

void fragment() {
	float beat = floor(TIME * (3.0 + custom.z * 6.0) + custom.x * 9.0);
	float heat = 0.0;
	int lanes = custom.w > 0.5 ? 6 : 3;
	for (int n = 0; n < lanes; n++) {
		float lane = float(n) + custom.x * 7.0;
		// Each current shows only part of the time, on part of the body.
		float is_on = step(hash(vec2(beat * 0.5, lane)), 0.4 + max(custom.z, custom.w * 0.9) * 0.5);
		float low = hash(vec2(beat, lane + 3.0)) * 0.6;
		float window = smoothstep(low, low + 0.1, UV.y) * (1.0 - smoothstep(low + 0.35, low + 0.5, UV.y));
		window = mix(window, 1.0, max(custom.z * 0.6, custom.w * 0.5));
		float away = zigzag(UV, lane, beat);
		heat = max(heat, is_on * window * (0.35 * exp(-away / 0.03) + 0.75 * exp(-away * away / mix(0.00012, 0.00007, custom.w))));
	}
	heat *= smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.9, UV.y);
	heat -= (1.0 - custom.y) * 0.7;
	vec3 glow = mix(warm, cold, custom.z);
	vec4 done = electric_heat(clamp(heat, 0.0, 1.0), mix(ELECTRIC_MID, glow, 0.3));
	// The haze is thick in the middle of the body and has no edge.
	float front = FRONT_FACING ? clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0) : 0.0;
	float ends = smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.7, UV.y);
	float drift = 0.7 + 0.3 * electric_noise(vec2(UV.x * 6.0 + custom.x * 20.0, UV.y * 4.0 - TIME * 1.6));
	vec4 haze = electric_over(vec4(0.0), ELECTRIC_MID * 0.9, pow(front, 5.0) * ends * drift * custom.w * custom.y * 0.3);
	done += haze * (1.0 - done.a);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
