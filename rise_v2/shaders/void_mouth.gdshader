shader_type spatial;
// The mouth of a portal, on a flat sheet from -1 to 1. Inside a glowing rim
// lies a dark that turns slowly. The near mouth has a wide bright rim, the
// far one a thin dim one. Used by PortalLook.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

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
	float ragged = (noise(vec2(cos(angle), sin(angle)) * 2.6 + TIME * 0.7) - 0.5) * 0.09;
	float edge = reach - 0.84 - ragged;
	float inside = smoothstep(0.02, -0.02, edge);
	float line = smoothstep(rim_width, 0.0, abs(edge));
	float halo = smoothstep(0.16, 0.0, edge) * (1.0 - inside);
	float turn = angle + reach * 5.0 - TIME * 1.6;
	float arms = noise(vec2(cos(turn), sin(turn)) * 2.0 + reach * 3.0);
	vec3 deep = rim_color * (0.03 + 0.22 * arms * arms * reach);
	float glow = clamp(line * rim_power, 0.0, 1.0);
	ALBEDO = mix(deep, mix(rim_color, core_color, line * line * 0.75), clamp(glow + halo, 0.0, 1.0));
	ALPHA = clamp(max(inside * darkness, max(glow * 0.95, halo * 0.35 * rim_power)), 0.0, 1.0) * smoothstep(0.0, 0.06, open);
}
