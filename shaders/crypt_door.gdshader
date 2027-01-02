// The dark inside a crypt gate: black, with green mist that drifts out.
// Used by CryptGate.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(0.07, 0.86, 0.55);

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
	float mist = noise(UV * vec2(3.0, 5.0) + vec2(0.0, TIME * 0.8)) * 0.6 + noise(UV * vec2(7.0, 9.0) + vec2(TIME * 0.3, TIME)) * 0.4;
	float low = smoothstep(0.1, 1.0, UV.y);
	float sides = pow(abs(UV.x * 2.0 - 1.0), 4.0);
	ALBEDO = color * (mist * mist * (0.35 + low) + sides * 0.5);
	ALPHA = 0.94;
}
