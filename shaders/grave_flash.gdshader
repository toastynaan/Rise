// A burst of cold light on the floor: a thin bright ring that runs
// outward with a soft trail behind it, and a glow in the middle that dies
// down. `age` goes from 0 to 1. Used by GraveFlash.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 color : source_color = vec3(0.07, 0.86, 0.55);
uniform float age = 0.0;
uniform float strength = 1.0;
uniform float seed = 0.0;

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
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float turn = atan(p.y, p.x);
	float front = 1.0 - pow(1.0 - age, 3.0);
	float ragged = (noise(vec2(turn * 4.0 + seed, age * 3.0)) - 0.5) * 0.16;
	float behind = front * 0.92 - r + ragged;
	float fade = 1.0 - smoothstep(0.4, 1.0, age);
	float ring = step(0.0, behind) * (1.15 - behind / (0.04 + 0.16 * fade));
	float claws = pow(noise(vec2(turn * 7.0 + seed, r * 2.0)), 2.0) * step(0.0, behind) * smoothstep(0.0, 0.3, r) * 1.3;
	float middle = 1.1 - r / max(0.34 * (1.0 - age), 0.001);
	float heat = max(max(ring, claws * fade), middle) * clamp(strength, 0.0, 1.2);
	heat -= (1.0 - fade) * 0.8;
	vec4 done = paint(heat, color * 0.08, color * 0.42, color, vec3(0.78, 1.0, 0.9) * 1.2);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
