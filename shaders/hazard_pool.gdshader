// A pool of lava or cold fire on the ground, with an edge in the danger
// colour. Used by HazardPool.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform vec3 lava : source_color = vec3(1.0, 0.42, 0.11);
uniform vec3 edge : source_color = vec3(1.0, 0.18, 0.52);
uniform float life = 1.0;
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
	float reach = length(p);
	float rim = (0.86 + 0.14 * noise(normalize(p + 0.0001) * 2.2 + seed)) * (0.4 + 0.6 * life);
	float inside = step(reach, rim);
	// Dark crust that drifts apart, with flat steps of light under it.
	float crust = noise(p * 3.2 + seed + vec2(TIME * 0.25, TIME * 0.17)) * 0.65 + noise(p * 7.5 - seed - TIME * 0.2) * 0.35;
	vec3 color = mix(lava * 0.16, lava, step(0.42, crust));
	color = mix(color, lava * 1.5 + 0.18, step(0.62, crust));
	color = mix(color, edge, step(rim - 0.07, reach));
	ALBEDO = color;
	ALPHA = inside * mix(0.0, 0.92, smoothstep(0.0, 0.5, life));
}
