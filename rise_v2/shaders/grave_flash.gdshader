// A burst of cold light on the floor: a thin bright ring that runs
// outward with a soft trail behind it, and a glow in the middle that dies
// down. `age` goes from 0 to 1. Used by GraveFlash.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 color : source_color = vec3(0.6, 0.28, 1.0);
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
	float ragged = (noise(vec2(turn * 4.0 + seed, age * 3.0)) - 0.5) * 0.1;
	float behind = front * 0.92 - r + ragged;
	float ring = smoothstep(-0.03, 0.02, behind) * exp(-max(behind, 0.0) * 11.0);
	float cracks = pow(noise(vec2(turn * 7.0 + seed, r * 2.0)), 3.0) * smoothstep(front, 0.0, r);
	float middle = exp(-r * r * 9.0) * (1.0 - age);
	float fade = 1.0 - smoothstep(0.45, 1.0, age);
	float light = (ring * 1.1 + cracks * 1.3) * fade + middle * 0.9;
	ALBEDO = mix(color, vec3(1.0, 0.92, 1.0), clamp(ring * fade * 0.6 + middle * 0.5, 0.0, 0.7));
	ALPHA = clamp(light * strength, 0.0, 1.0);
}
