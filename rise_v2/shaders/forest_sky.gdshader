// The day over the forest: blue, with slow white clouds that have a lit side
// and a shaded one, and two rows of far round trees. Over the way down the
// sky stays clear and has a warm glow at its foot, so that the great ring
// stands out there from anywhere. The haze in the forest takes its colour
// from here. Used by ForestWeather.
shader_type sky;

uniform vec3 high_color : source_color = vec3(0.20, 0.62, 0.92);
uniform vec3 low_color : source_color = vec3(0.66, 0.90, 0.95);
uniform vec3 cloud_color : source_color = vec3(1.0, 0.98, 0.94);
uniform vec3 cloud_shade : source_color = vec3(0.70, 0.86, 0.94);
// How much of the sky the clouds take, 0 to 1.
uniform float cloud_share = 0.5;
// Above 1, so that white stays white in the picture.
const float cloud_light = 1.35;
// The haze towards the way down, and on the other side.
uniform vec3 mist_color : source_color = vec3(0.70, 0.88, 0.72);
uniform vec3 far_color : source_color = vec3(0.60, 0.84, 0.80);
uniform vec3 warm_color : source_color = vec3(1.0, 0.86, 0.54);
uniform vec3 tree_color : source_color = vec3(0.30, 0.56, 0.30);
uniform vec3 sun_color : source_color = vec3(1.0, 0.94, 0.78);
// Where the way down is, and where the sun stands.
uniform vec3 way_down = vec3(0.0, 0.0, -112.0);
uniform vec3 sun_way = vec3(-0.5, 0.5, 0.6);
uniform float brightness = 1.0;
// The colour that takes over when the floor collapses, and how far it has.
uniform vec3 doom_color : source_color = vec3(0.42, 0.05, 0.06);
uniform float doom = 0.0;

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

// Heaps of round puffs, large ones made of small ones.
float puffs(vec3 p) {
	float total = 0.0;
	float share = 0.56;
	for (int n = 0; n < 4; n++) {
		total += share * (1.0 - abs(noise(p) * 2.0 - 1.0));
		p = p * 2.13 + 3.7;
		share *= 0.48;
	}
	return total;
}

// The top edge of a row of round trees on rolling hills. `around` goes once
// around from 0 to 1.
float tree_line(float around, float hills, float trees, float count) {
	float spot = around * count;
	float mine = floor(spot);
	float across = fract(spot) * 2.0 - 1.0;
	float own = hash(vec3(mod(mine, count), 7.0, count));
	float crown = pow(max(1.0 - across * across, 0.0), 0.6) * trees * (0.40 + 0.60 * own);
	// Leaves along the edge.
	crown += trees * (0.34 * noise(vec3(spot * 5.0, count, 0.0)) + 0.20 * noise(vec3(spot * 13.0, count, 4.0)) - 0.27);
	float turn = around * 6.28318;
	return hills * (0.5 + 0.28 * sin(turn * 3.0 + count) + 0.22 * sin(turn * 7.0 + 1.3)) + crown;
}

void sky() {
	vec3 way = normalize(EYEDIR);
	vec2 flat_way = normalize(way.xz + vec2(0.0001));
	vec2 to_exit = normalize(way_down.xz - POSITION.xz + vec2(0.0001));
	float toward = dot(flat_way, to_exit);
	float height = max(way.y, 0.0);

	vec3 haze = mix(far_color, mist_color, smoothstep(-0.9, 0.35, toward));
	float warmth = smoothstep(0.80, 1.0, toward) * (1.0 - smoothstep(0.0, 0.26, height));
	vec3 low = mix(mix(haze, low_color, 0.6), warm_color, warmth * 0.55);
	vec3 color = mix(low, high_color, smoothstep(0.0, 0.52, height));
	if (AT_CUBEMAP_PASS) {
		// What the haze between the trees looks like.
		color = mix(haze, warm_color, warmth * 0.45);
	} else {
		vec3 sun = normalize(sun_way);
		float near_sun = clamp(dot(way, sun), 0.0, 1.0);
		color += sun_color * (0.22 * pow(near_sun, 24.0) + 0.9 * smoothstep(0.9990, 0.9994, near_sun));

		if (height > 0.02) {
			vec3 at = way * vec3(3.4, 6.2, 3.4) + vec3(TIME * 0.006, 0.0, TIME * 0.003);
			// Large heaps stand low in the sky. There are few straight above,
			// and none behind the great ring.
			float room = cloud_share * (1.0 - 0.75 * smoothstep(0.18, 0.80, height)) - 0.8 * smoothstep(0.90, 0.985, toward);
			float large = noise(at * 0.55 + 9.0) * 0.8 + noise(at * 1.2 + 2.0) * 0.2;
			float small = puffs(at * 1.25);
			float heap = large + (small - 0.62) * 0.42;
			float edge = 0.86 - room * 0.55;
			float cover = smoothstep(edge, edge + 0.018, heap);
			// The side towards the sun is white, the other has two tones, and
			// so has the flat foot.
			float dip = small - puffs((at + sun * 0.20) * 1.25) + (heap - edge) * 0.35;
			float lit = 0.25 + 0.40 * smoothstep(-0.12, -0.07, dip) + 0.35 * smoothstep(0.03, 0.08, dip);
			vec3 cloud = mix(cloud_shade, cloud_color, lit) * cloud_light;
			cloud = mix(cloud, low, 0.45 * (1.0 - smoothstep(0.03, 0.24, height)));
			color = mix(color, cloud, cover * smoothstep(0.02, 0.10, height));
		}
		float around = atan(way.z, way.x) / 6.28318 + 0.5;
		vec3 behind = mix(haze, warm_color, warmth * 0.4);
		color = mix(color, mix(behind, tree_color, 0.24), step(way.y, tree_line(around, 0.072, 0.040, 88.0)));
		color = mix(color, mix(behind, tree_color, 0.46), step(way.y, tree_line(around + 0.37, 0.034, 0.042, 61.0)));
	}
	float light = dot(color, vec3(0.3, 0.55, 0.15));
	COLOR = mix(color, doom_color * (0.35 + light), doom) * brightness;
}
