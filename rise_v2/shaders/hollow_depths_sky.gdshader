// The far view of The Hollow Depths: a cave without an end. Four walls of rock
// stand behind one another, each darker than the one behind it. On one side of
// the way down is a great mouth full of cold light, on the other a hollow that
// burns orange.
// The highest rock is almost black, and glow-worms sit on it. Used by
// WorldWeather in place of world_sky, with the colours of a WorldMood:
//
//   mist_color   the cold light        ridge_color    the nearest wall
//   high_color   the dark above        ridge_height   how low the roof hangs
//   warm_color   the burning hollow    stars          glow-worms
//
// The haze takes its colour from here, so the cubemap gets a plain version.
shader_type sky;

uniform vec3 high_color : source_color = vec3(0.02, 0.05, 0.08);
uniform vec3 mist_color : source_color = vec3(0.18, 0.55, 0.62);
uniform vec3 far_color : source_color = vec3(0.08, 0.24, 0.32);
uniform vec3 warm_color : source_color = vec3(1.0, 0.45, 0.18);
uniform vec3 ridge_color : source_color = vec3(0.02, 0.04, 0.06);
uniform float ridge_height = 0.5;
uniform float ridge_sharpness = 0.5;
uniform vec3 cloud_color : source_color = vec3(0.4, 0.4, 0.55);
uniform float clouds = 0.0;
uniform float stars = 0.5;
uniform vec3 sun_color : source_color = vec3(1.0);
uniform vec3 sun_way = vec3(-0.5, 0.5, 0.6);
uniform vec3 way_down = vec3(0.0, 0.0, -100.0);
uniform vec3 doom_color : source_color = vec3(0.36, 0.04, 0.05);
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

// A thin stone that hangs from an edge: how far down it reaches here. `around`
// goes once around from 0 to 1.
float needle(float around, float count, float own) {
	float spot = around * count;
	float mine = mod(floor(spot), count);
	float middle = 0.3 + 0.4 * hash(vec3(mine, own, 2.0));
	float width = 0.10 + 0.22 * hash(vec3(mine, own, 5.0));
	float tall = max(hash(vec3(mine, own, 9.0)) - 0.45, 0.0) * 1.8;
	float gap = clamp(1.0 - abs(fract(spot) - middle) / width, 0.0, 1.0);
	return gap * gap * tall;
}

// Whether the rock of one wall is in the way. `roof` is where its roof hangs,
// `foot` how high its ground stands, `thick` how much of it is pillars.
float wall(vec2 flat_way, float height, float around, float own, float width, float roof, float foot, float thick) {
	float bend = 0.10 * (noise(vec3(flat_way * 4.0, own + height * 3.0)) - 0.5);
	vec2 at = flat_way + vec2(-flat_way.y, flat_way.x) * bend;
	float low = noise(vec3(at * width, own));
	float fine = noise(vec3(at * width * 3.1, own + 4.0));
	float roof_edge = roof + 0.55 * (low - 0.5) + 0.10 * (fine - 0.5);
	roof_edge -= 0.16 * needle(around, floor(width * 26.0), own);
	float foot_edge = foot + 0.16 * (fine - 0.4) + 0.12 * (noise(vec3(at * width * 1.7, own + 8.0)) - 0.5);
	float column = noise(vec3(at * width * 1.6, own + 20.0));
	float flare = pow(abs(height - mix(foot, roof, 0.45)) * 1.6, 2.0);
	float solid = max(step(roof_edge, height), step(height, foot_edge));
	return max(solid, step(1.0 - thick, column + flare * 0.5));
}

// How far a line of sight is from the middle of a great opening, which stands
// `aside` of the north. 1 is its edge. The edge is uneven, and taller than wide.
float opening(vec3 way, float aside, float middle, float size, float own) {
	float across = atan(way.x, -way.z) - aside;
	vec2 at = vec2(across, way.y - middle);
	at += 0.10 * size * (noise(vec3(way.xy * 14.0, own)) - 0.5) * 4.0;
	at.x += at.y * 0.25;
	return length(at * vec2(1.35, 0.80)) / size;
}

void sky() {
	vec3 way = normalize(EYEDIR);
	vec2 flat_way = normalize(way.xz + vec2(0.0001));
	vec2 to_exit = normalize(way_down.xz - POSITION.xz + vec2(0.0001));
	float toward = dot(flat_way, to_exit);
	float height = max(way.y, 0.0);
	vec3 haze = mix(far_color, mist_color, smoothstep(-0.9, 0.6, toward));
	vec3 color = mix(haze, high_color, smoothstep(0.02, 0.62, height));
	if (!AT_CUBEMAP_PASS) {
		float around = atan(way.z, way.x) / 6.28318 + 0.5;
		// How strongly the light comes through on this side.
		float light = 0.55 + 0.45 * smoothstep(-0.5, 0.8, toward);
		vec3 cold = mist_color * light;
		float bright = noise(vec3(flat_way * 2.3, 60.0 + height * 1.4));
		color = mix(cold * 1.25, cold * 1.9 + 0.10, step(0.52, bright));
		color = mix(color, vec3(0.80, 1.0, 1.0) * (0.45 + 0.75 * light), step(0.66, bright));
		color = mix(color, cold * 0.86, wall(flat_way, height, around, 1.0, 2.2, 0.62, 0.02, 0.44));
		vec3 middle = mix(cold * 0.50, high_color, smoothstep(0.1, 0.8, height) * 0.5);

		float side = sign(sun_way.x);
		float mouth = opening(way, -0.60 * side, 0.15, 0.19, 11.0);
		float hollow = opening(way, 0.62 * side, 0.14, 0.14, 23.0);

		color = mix(color, middle, wall(flat_way, height, around, 2.0, 1.7, 0.60, 0.05, 0.40));
		// The mouth: three rims of rock, each brighter, and white light behind.
		color = mix(color, mist_color * 0.78, step(mouth, 1.0));
		color = mix(color, mist_color * 1.20, step(mouth, 0.74 + 0.10 * bright));
		color = mix(color, mist_color * 1.5 + 0.26, step(opening(way, -0.62 * side, 0.12, 0.19, 17.0), 0.44));
		// The hollow: rock that glows in two tones, and a slit of fire.
		vec3 burning = mix(warm_color * 0.42, warm_color * 0.80, step(0.5, noise(vec3(way.x * 13.0, way.y * 5.0, way.z * 13.0))));
		burning = mix(burning, vec3(1.0, 0.76, 0.40) * 1.2, step(opening(way, 0.66 * side, 0.15, 0.14, 29.0), 0.36));
		color = mix(color, burning, step(hollow, 1.0));
		vec3 near = mix(mix(cold * 0.20, ridge_color, 0.45), high_color * 0.6, smoothstep(0.1, 0.7, height) * 0.7);
		float roof = 0.78 - 0.45 * ridge_height;
		float front = wall(flat_way, height, around, 3.0, 1.35, roof, 0.07, 0.36);
		// The nearest wall leaves both free, but for the stones that hang into them.
		float hangs = step(roof + 0.02 - 0.30 * needle(around, 44.0, 6.0), height);
		front = mix(front, hangs, step(min(mouth, hollow), 1.0));
		color = mix(color, near, front);
		float rock = noise(vec3(way * vec3(7.0, 2.0, 7.0)));
		color *= mix(1.0, 0.82, front * step(0.55, rock));

		// Glow-worms on the dark rock.
		if (stars > 0.0) {
			vec3 cell = floor(way * 110.0);
			float lucky = hash(cell);
			float flock = smoothstep(0.42, 0.75, noise(way * 5.0 + 9.0));
			float dot_size = length(fract(way * 110.0) - 0.5);
			float twinkle = 0.65 + 0.35 * sin(TIME * 0.8 + lucky * 700.0);
			color += (mist_color + 0.25) * step(1.0 - 0.16 * stars * flock, lucky) * smoothstep(0.32, 0.12, dot_size) * twinkle * front * smoothstep(0.16, 0.34, height);
		}
	}
	float tone = dot(color, vec3(0.3, 0.55, 0.15));
	COLOR = mix(color, doom_color * (0.35 + tone * 1.4), doom);
}
