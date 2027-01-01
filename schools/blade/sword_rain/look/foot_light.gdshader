// The light in the ground around a sword that stands in it: bright cracks of light
// at its foot, and a ring that runs outward when it lands. Used by rain_sword.gd,
// on a flat square of 2 x 2 meters.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/blade/shared/steel.gdshaderinc"

// Seconds since it landed, how much of it is left, its radius in meters, and a
// number of its own.
instance uniform vec4 light_now = vec4(0.0, 1.0, 1.4, 0.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float away = length(p);
	float angle = atan(p.y, p.x);
	float seed = light_now.w * 20.0;
	float left = light_now.y;
	float meters = light_now.z;

	// The wave it throws up when it lands.
	float age = clamp(light_now.x / 0.28, 0.0, 1.0);
	float at = mix(0.15, 0.94, 1.0 - pow(1.0 - age, 2.5));
	float torn = paint_noise(vec2(cos(angle) * 4.0 + seed, sin(angle) * 4.0));
	float wave = 0.085 * (1.0 - age) * (0.4 + torn) - step(1.0, age) - abs(away - at);

	// Jagged light round its foot.
	float spikes = paint_noise(vec2(cos(angle) * 5.0 + seed, sin(angle) * 5.0 + seed)) * 0.6 + paint_noise(vec2(cos(angle) * 12.0, sin(angle) * 12.0 + seed)) * 0.4;
	float breath = 0.94 + 0.06 * sin(light_now.x * 7.0 + seed);
	float foot = (0.1 + 0.34 * spikes * spikes) * left * breath - away * 0.8;

	float edge = max(wave, foot) * meters;
	float white = max(hard(0.0, (foot - 0.045) * meters), hard(0.0, wave * meters));
	float soft = 0.55 * left * exp(-away * 3.2);
	vec4 done = steel(edge, white, 0.0, 0.0);
	done.rgb += mix(mid, core, 0.5) * soft * (1.0 - done.a) * smoothstep(1.0, 0.7, away);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
