shader_type spatial;
// A place where the floor is folded away, on a flat sheet from -1 to 1. A
// dark middle, arms that turn inward and a thin violet edge. Used by the
// rifts, collapses and black holes of the Void school.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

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
	float edge = 0.93 + (noise(way * 3.0) - 0.5) * 0.05;
	float inside = smoothstep(edge, edge - 0.05, reach);
	float line = smoothstep(0.035, 0.0, abs(reach - edge + 0.02));
	float seal = smoothstep(0.02, 0.0, abs(reach - 0.82)) * sealed;
	float dark = smoothstep(0.95, 0.1, reach) * darkness * (0.75 + 0.25 * arms);
	float streak = smoothstep(0.52, 0.9, arms) * smoothstep(0.05, 0.6, reach) * inside;
	float light = clamp(line * 0.8 + streak * 0.55 + seal, 0.0, 1.0);
	ALBEDO = mix(vec3(0.008, 0.0, 0.016), mix(tint, vec3(1.0, 0.85, 1.0), line * 0.25 + seal * 0.5), light);
	ALPHA = clamp(max(dark * inside, light * 0.8), 0.0, 1.0) * fade;
}
