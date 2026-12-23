// A ball of thin clear ice: a frosted rim, cracks that glow, and see-through
// in the middle. Used by SnowGlobe.
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.62, 0.85, 1.0);
// 0 whole, 1 about to break.
uniform float cracks = 0.0;
uniform float opacity = 1.0;

varying vec3 rest;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(hash(cell), hash(cell + vec3(1.0, 0.0, 0.0)), f.x), mix(hash(cell + vec3(0.0, 1.0, 0.0)), hash(cell + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float high = mix(mix(hash(cell + vec3(0.0, 0.0, 1.0)), hash(cell + vec3(1.0, 0.0, 1.0)), f.x), mix(hash(cell + vec3(0.0, 1.0, 1.0)), hash(cell + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(low, high, f.z);
}

void vertex() {
	rest = VERTEX;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.2);
	float frost = noise(rest * 7.0) * 0.6 + noise(rest * 19.0) * 0.4;
	float foot = smoothstep(0.1, -0.7, rest.y);
	float vein = 1.0 - smoothstep(0.0, 0.035, abs(noise(rest * 4.5) - 0.5));
	float shown = vein * smoothstep(1.0 - cracks, 1.15 - cracks, noise(rest * 2.0) + cracks * 0.25);
	float gleam = pow(clamp(dot(NORMAL, normalize(vec3(-0.4, 0.7, 0.6))), 0.0, 1.0), 28.0);
	ALBEDO = mix(tint * (0.45 + 0.55 * frost), vec3(0.95, 1.0, 1.0), clamp(shown + gleam, 0.0, 1.0));
	ALPHA = opacity * clamp(0.07 + rim * (0.35 + 0.5 * frost) + foot * frost * 0.35 + shown * 0.8 + gleam * 0.7, 0.0, 0.9);
}
