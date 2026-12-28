// A ball of thin clear ice: a frosted rim, cracks that glow, and see-through
// in the middle. Used by SnowGlobe.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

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
	float frost = noise(rest * 7.0) * 0.6 + noise(rest * 19.0) * 0.4;
	float vein = 1.0 - abs(noise(rest * 4.5) - 0.5) / 0.05;
	float shown = vein * step(1.0 - cracks, noise(rest * 2.0) + cracks * 0.25);
	// A window of clear glass: a hard rim with frost that grows in from it, and
	// two painted gleams.
	float rim = 1.15 - facing / (0.34 + (frost - 0.5) * 0.5);
	float gleam = dot(NORMAL, normalize(vec3(-0.45, 0.55, 0.7)));
	float shine = max(hard(0.965, gleam), hard(0.93, gleam) * step(gleam, 0.945)) * 0.95;
	float heat = max(max(rim, shown), shine) - (1.0 - opacity) * 0.9;
	vec4 done = paint(heat, vec3(0.045, 0.16, 0.33), tint * 0.45, tint, vec3(0.95, 1.0, 1.0) * 1.15);
	float glass = (0.08 + hard(0.0, -0.35 - rest.y + (frost - 0.5) * 0.5) * 0.5) * opacity;
	done += vec4(vec3(0.85, 0.95, 1.0) * glass, glass) * (1.0 - done.a);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
