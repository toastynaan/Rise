shader_type spatial;
// A place where the floor is folded away, on a flat sheet from -1 to 1. A
// dark middle, arms that turn inward and a thin violet edge. Used by the
// rifts, collapses and black holes of the Void school.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.62, 0.24, 0.92);
// 0 invisible, 1 full strength.
uniform float fade = 1.0;
// How far the dark reaches, as a share of the whole.
uniform float darkness = 0.75;
uniform float spin = 1.0;
// Above 0 a second, solid line runs around it: nothing gets out.
uniform float sealed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	float reach = length(place);
	float turn = atan(place.y, place.x) + log(max(reach, 0.03)) * 2.2 + TIME * spin;
	vec2 way = vec2(cos(turn), sin(turn));
	float arms = noise(way * 2.4 + 3.0) * 0.65 + noise(way * 6.0 + reach * 4.0) * 0.35;
	float edge = 0.9 + (noise(way * 3.0) - 0.5) * 0.12;
	float inside = step(reach, edge);
	// Arms of violet turn inward over a flat dark, and a bright line holds
	// it all in.
	float arm = (arms - 0.5) * 3.4 * smoothstep(0.08, 0.5, reach) * inside;
	float line = 1.1 - abs(reach - edge + 0.03) / 0.04;
	float seal = (1.1 - abs(reach - 0.76) / 0.022) * sealed;
	float heat = max(max(arm * 0.7, line), seal) - (1.0 - fade) * (0.4 + arms);
	vec4 light = paint(heat, vec3(0.012, 0.0, 0.03), tint * 0.3, tint, vec3(1.0, 0.86, 1.0) * 1.2);
	float dark = inside * clamp(darkness * mix(1.15, 0.72, hard(0.62, reach + arms * 0.2)), 0.0, 1.0) * fade;
	vec4 done = light + vec4(vec3(0.008, 0.0, 0.02) * dark, dark) * (1.0 - light.a);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
