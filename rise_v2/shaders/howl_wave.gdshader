// One wave of a howl: a curved wall of cold breath, brightest at its front
// foot. Drawn by HowlWave.
// UV.x runs along the bend, UV.y from the foot up.
// INSTANCE_CUSTOM  x = seed, y = strength, z = 1 if it goes all round
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.4, 0.68, 0.9);
uniform vec3 pale : source_color = vec3(0.93, 0.98, 1.0);

varying flat vec4 custom;

void vertex() {
	custom = INSTANCE_CUSTOM;
}

void fragment() {
	float ends = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x);
	ends = mix(ends, 1.0, custom.z);
	float count = 26.0 + custom.z * 60.0;
	float lane = UV.x * count + custom.x * 30.0 + UV.y * 1.4;
	float own = paint_hash(vec2(floor(lane), floor(custom.x * 9.0)));
	// Breath that combs upward in tongues.
	float tall = (0.35 + 0.65 * own) * ends;
	float tongue = 1.0 - abs(fract(lane) - 0.5) * 2.0 / max(1.25 - UV.y / max(tall, 0.01), 0.01);
	float foot = 1.0 - UV.y / (0.2 * ends + 0.001);
	float heat = max(tongue * 0.85, foot * 1.2) - (1.0 - clamp(custom.y, 0.0, 1.0)) * (0.5 + own * 0.6);
	vec4 done = paint(heat, deep * 0.12, deep * 0.6, mix(deep, pale, 0.4), pale * 1.15);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
