// The noise that all shaders of the forest share, so that their shapes fit
// together.
float flat_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float flat_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(flat_hash(cell), flat_hash(cell + vec2(1.0, 0.0)), f.x), mix(flat_hash(cell + vec2(0.0, 1.0)), flat_hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}
