// The glowing plates that the Fireball and its blast are made of.

vec3 plate_hash(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

// For the plate at `p`:  x = how far its border is, y = a number of its own.
vec2 find_plate(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	float first = 9.0;
	float second = 9.0;
	float own = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 at = vec3(float(x), float(y), float(z));
				vec3 random = plate_hash(cell + at);
				// Some plates push the others aside. That makes their borders round.
				float away = length(at + 0.15 + random * 0.7 - f) - random.y * 0.32;
				if (away < first) {
					second = first;
					first = away;
					own = random.x;
				} else if (away < second) {
					second = away;
				}
			}
		}
	}
	return vec2(second - first, own);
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
