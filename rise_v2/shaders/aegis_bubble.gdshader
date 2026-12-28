shader_type spatial;
// The player's barrier: a thin bright outline, clear in the middle. Cracks
// grow as it wears down, and the side that was struck lights up.
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.95, 0.66, 0.24);
uniform vec3 pale : source_color = vec3(1.0, 0.96, 0.82);
// How full it is, from 0 to 1.
uniform float share = 1.0;
uniform float strength = 1.0;
// Where the last blow landed, as a direction, and how fresh it is.
uniform vec3 hit_way = vec3(0.0, 0.0, 1.0);
uniform float hit_light = 0.0;

varying vec3 rest;

vec2 cell(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

void vertex() {
	rest = normalize(VERTEX);
}

void fragment() {
	float away = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec2 p = vec2(atan(rest.x, rest.z) * 2.2, rest.y * 3.0) * 1.5;
	vec2 base = floor(p);
	float first = 8.0;
	float second = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 at = base + vec2(float(x), float(y));
			float d = distance(p, at + cell(at));
			if (d < first) { second = first; first = d; } else if (d < second) { second = d; }
		}
	}
	float plate = second - first;
	float struck = smoothstep(0.5, 1.0, dot(rest, normalize(hit_way))) * hit_light;
	float worn = smoothstep(0.8, 0.15, share);
	// A thin hard outline. Where a blow lands, the plates light up.
	float rim = 1.05 - abs(away - 0.78) / 0.13;
	float seam = 1.0 - plate / 0.09;
	float heat = max(rim, seam * clamp(struck * 1.4 + worn * 0.55 * smoothstep(0.15, 0.6, away), 0.0, 1.1));
	heat = heat * strength;
	vec4 done = paint(heat, vec3(0.3, 0.16, 0.015), deep * 0.75, mix(deep, pale, 0.35), pale * 1.2);
	float glass = (hard(0.45, away) * 0.1 + hard(0.35, struck) * 0.3) * strength;
	done += vec4(mix(deep, pale, 0.5) * glass, glass) * (1.0 - done.a);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
