shader_type spatial;
// The mouth of a portal, on a flat sheet from -1 to 1. Inside a glowing rim
// lies a dark that turns slowly. The near mouth has a wide bright rim, the
// far one a thin dim one. Used by PortalLook.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 rim_color : source_color = vec3(0.72, 0.3, 1.0);
uniform vec3 core_color : source_color = vec3(1.0, 0.86, 1.0);
// 0 shut, 1 wide open.
uniform float open = 1.0;
uniform float rim_width = 0.1;
uniform float rim_power = 1.0;
// How solid the dark inside is.
uniform float darkness = 0.7;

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
	// It shuts from the sides, like an eye.
	place.x /= max(open, 0.02);
	float reach = length(place);
	float angle = atan(place.y, place.x);
	vec2 way = vec2(cos(angle), sin(angle));
	float ragged = (noise(way * 2.6 + TIME * 0.7) - 0.5) * 0.12 + (noise(way * 7.0 - TIME * 1.9) - 0.5) * 0.07;
	float edge = reach - 0.82 - ragged;
	// The rim is torn on its outside and clean on its inside.
	float heat = (1.25 - max(edge, 0.0) / (rim_width * 0.9) - max(-edge, 0.0) / (rim_width * 0.55)) * clamp(rim_power, 0.55, 1.1);
	float turn = angle + reach * 5.0 - TIME * 1.6;
	float arms = noise(vec2(cos(turn), sin(turn)) * 2.0 + reach * 3.0);
	float inside = hard(0.0, -edge);
	heat = max(heat, inside * (arms - 0.45) * 1.5 * reach) * smoothstep(0.0, 0.06, open);
	vec4 light = paint(heat, vec3(0.012, 0.0, 0.03), rim_color * 0.32, rim_color, core_color * 1.2);
	float dark = inside * darkness * smoothstep(0.0, 0.06, open);
	vec4 done = light + vec4(rim_color * 0.025 * dark, dark) * (1.0 - light.a);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
