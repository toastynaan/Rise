// Fire that pours down out of a rift: a sheet that hangs from its upper edge.
// Used by HellgateFall.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 deep_color : source_color = vec3(0.8, 0.1, 0.015);
uniform vec3 mid_color : source_color = vec3(1.0, 0.38, 0.05);
uniform vec3 core_color : source_color = vec3(1.0, 0.86, 0.5);
// Width and height in meters.
uniform vec2 size = vec2(9.0, 6.0);
uniform float seed = 0.0;
uniform float opacity = 1.0;
// How far down it has poured, 0 to 1.
uniform float reach = 1.0;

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
	// down is 0 at the rift and 1 on the floor. It falls faster and faster.
	float down = UV.y;
	float fall = sqrt(down + 0.05) * size.y * 1.25 - TIME * 7.0;
	float across = (UV.x - 0.5) * size.x;
	float low = noise(vec2(across * 1.5 + seed, fall * 0.55 + seed));
	float fine = noise(vec2(across * 4.2 - seed, fall * 1.3));
	float strands = noise(vec2(across * 2.6 + seed * 3.0, fall * 0.16));
	float wave = low * 0.45 + fine * 0.25 + strands * 0.3;
	// Splashes up where it meets the floor.
	float splash = smoothstep(0.78, 1.0, down);
	float body = 0.44 - 0.2 * down + splash * 0.4;
	float sides = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);
	float fire = smoothstep(0.42, 1.0, wave + body * 0.62 - 0.05) * sides;
	fire *= smoothstep(reach + 0.02, reach - 0.12, down) * smoothstep(1.0, 0.985, down);
	fire *= opacity * mix(0.1, 1.0, smoothstep(2.5, 9.0, length(VERTEX)));
	vec3 color = mix(deep_color, mid_color, smoothstep(0.1, 0.65, fire));
	color = mix(color, core_color, smoothstep(0.7, 1.0, fire) * 0.7);
	ALBEDO = color * fire * 0.62;
	ALPHA = clamp(fire * 0.55, 0.0, 0.75);
	PREMUL_ALPHA_FACTOR = 1.0;
}
