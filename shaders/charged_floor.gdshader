// What lightning leaves on the floor, on a flat square from -1 to 1. Used by
// FloorCharges.
// INSTANCE_CUSTOM  x = seed, y = how far its time has run (0 to 1),
//                  z = 0 a live floor, 1 a mark where a bolt will strike,
//                  2 a burn
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"
#include "res://schools/lightning/shared/electric.gdshaderinc"

uniform vec3 glow : source_color = vec3(0.28, 0.66, 1.0);

varying flat vec4 custom;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// Jagged lines that run out from the middle.
float rays(float angle, float reach, float count, float seed, float beat) {
	float lane = angle * count;
	float slot = floor(lane);
	float bend = (noise(vec2(reach * 14.0, slot * 7.0 + seed * 31.0 + beat)) - 0.5) * 0.9;
	float away = abs(fract(lane) - 0.5 + bend * smoothstep(0.0, 0.3, reach));
	float far = 0.45 + 0.55 * hash(vec2(slot, seed + beat * 0.1));
	float line = away * (0.35 + reach);
	return (0.4 * exp(-line / 0.03) + 0.6 * exp(-line * line / 0.00035)) * smoothstep(far, far - 0.25, reach);
}

void vertex() {
	custom = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	float reach = length(place);
	float angle = atan(place.y, place.x) / TAU + 0.5;
	float beat = floor(TIME * 12.0 + custom.x * 5.0);
	vec3 dark = vec3(0.03, 0.02, 0.15);
	vec3 rim_color = vec3(0.16, 0.13, 0.85);
	vec4 done = vec4(0.0);
	if (custom.z < 0.5) {
		float fade = 1.0 - smoothstep(0.55, 1.0, custom.y);
		float crawl = rays(angle, reach, 9.0, custom.x, beat) * smoothstep(0.0, 0.2, reach);
		float rim = 1.0 - abs(reach - 0.9 - (noise(vec2(angle * 30.0, beat)) - 0.5) * 0.12) / 0.045;
		float heat = max(crawl * 1.05, rim * 0.85 * step(0.4, noise(vec2(angle * 14.0, beat * 1.7)))) - (1.0 - fade) * 0.9;
		done = electric_heat(clamp(heat, 0.0, 1.0), ELECTRIC_MID);
	} else if (custom.z < 1.5) {
		// The ring closes until the bolt comes down.
		float ring = 1.0 - abs(reach - mix(0.92, 0.12, custom.y)) / 0.055;
		float notch = step(0.5, fract(angle * 8.0 + custom.y * 0.6));
		float rim = (1.0 - abs(reach - 0.92) / 0.05) * notch;
		float heat = max(ring * 0.95, rim * 0.72) * smoothstep(0.0, 0.1, custom.y);
		done = paint(heat, dark, rim_color, glow, vec3(0.9, 0.97, 1.0) * 1.2);
	} else {
		float grain = noise(place * 5.0 + custom.x * 40.0);
		float left = 1.0 - smoothstep(0.55, 1.0, custom.y);
		float burn = smoothstep(0.0, 0.45, 0.55 - reach + (grain - 0.5) * 0.4) * left;
		float fork = smoothstep(0.25, 0.8, rays(angle, reach, 7.0, custom.x, 0.0)) * left;
		float cover = max(burn * 0.5, fork * 0.7);
		// For a moment the branches still burn.
		float ember = (1.0 - smoothstep(0.06, 0.2, custom.y)) * fork;
		done = vec4(mix(vec3(0.014, 0.012, 0.03) * cover, glow * 1.2, ember), max(cover, ember));
	}
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
