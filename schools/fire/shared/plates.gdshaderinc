// The lumps that burning things are made of. They run into one another, and dark
// veins lie between them.

vec3 plate_hash(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

float lump_noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(plate_hash(cell).x, plate_hash(cell + vec3(1.0, 0.0, 0.0)).x, f.x), mix(plate_hash(cell + vec3(0.0, 1.0, 0.0)).x, plate_hash(cell + vec3(1.0, 1.0, 0.0)).x, f.x), f.y);
	float high = mix(mix(plate_hash(cell + vec3(0.0, 0.0, 1.0)).x, plate_hash(cell + vec3(1.0, 0.0, 1.0)).x, f.x), mix(plate_hash(cell + vec3(0.0, 1.0, 1.0)).x, plate_hash(cell + vec3(1.0, 1.0, 1.0)).x, f.x), f.y);
	return mix(low, high, f.z);
}

// For a place in the fire:  x = how far the next vein is, y = how high it bulges.
vec2 find_plate(vec3 p) {
	// Turned, or the lumps would stand in rows like boxes.
	const mat3 aside = mat3(vec3(0.36, 0.48, -0.80), vec3(-0.80, 0.60, 0.0), vec3(0.48, 0.64, 0.60));
	p = aside * p;
	float big = lump_noise(p * 1.1);
	float small = lump_noise(aside * p * 2.7 + 7.0);
	return vec2(abs(small * 0.5 + big * 0.5 - 0.5) * 2.0, smoothstep(0.16, 0.84, big * 0.55 + small * 0.45));
}

// Goes smoothly between 0 and 1.
float plate_wave(vec3 p) {
	return 0.5 + 0.5 * sin(p.x * 2.1 + sin(p.y * 1.7 + 1.0) * 1.9) * sin(p.z * 1.9 + sin(p.x * 1.3) * 1.7 + p.y);
}

// Bends space a little, or the cracks would be as straight as in glass.
vec3 bend_cracks(vec3 p) {
	vec3 wide = vec3(sin(p.y * 3.1 + p.z * 2.9), sin(p.z * 3.7 + p.x * 2.6 + 2.0), sin(p.x * 3.3 + p.y * 2.7 + 4.0));
	return p + wide * 0.17;
}
