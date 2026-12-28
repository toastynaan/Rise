// The night around the Astral Sanctum: a sky without a ground. Stars and
// nebulae lie above and below the horizon, and a huge broken moon hangs over
// the way on. Used through WorldMood.sky, so it takes the parameters of
// world_sky.gdshader. `cloud_color` and `ridge_color` paint the two nebulae.
//
// RuleShifts turns the rest: `shift` washes everything in `shift_color`,
// `lift` draws curtains of light that rise, `trails` draws the stars out into
// circles as if time ran away, and `meteors` lets stars fall.
shader_type sky;
render_mode use_half_res_pass;

uniform vec3 high_color : source_color = vec3(0.05, 0.04, 0.16);
uniform vec3 mist_color : source_color = vec3(0.30, 0.22, 0.52);
uniform vec3 far_color : source_color = vec3(0.14, 0.12, 0.36);
uniform vec3 warm_color : source_color = vec3(1.0, 0.78, 0.46);
uniform vec3 ridge_color : source_color = vec3(0.12, 0.42, 0.62);
uniform float ridge_height = 0.0;
uniform float ridge_sharpness = 0.0;
uniform vec3 cloud_color : source_color = vec3(0.52, 0.24, 0.62);
uniform float clouds = 0.6;
uniform float stars = 1.0;
uniform vec3 sun_color : source_color = vec3(1.0);
uniform vec3 sun_way = vec3(-0.5, 0.5, 0.6);
uniform vec3 way_down = vec3(0.0, 0.0, -112.0);
uniform vec3 doom_color : source_color = vec3(0.36, 0.04, 0.05);
uniform float doom = 0.0;

uniform vec3 shift_color : source_color = vec3(0.3, 0.9, 1.0);
uniform float shift = 0.0;
uniform float lift = 0.0;
uniform float trails = 0.0;
uniform float meteors = 0.0;

// The moon: the tangent of its half width, and how high it hangs.
const float MOON_SIZE = 0.25;
const float MOON_HEIGHT = 0.36;

float hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(hash(cell), hash(cell + vec3(1.0, 0.0, 0.0)), f.x), mix(hash(cell + vec3(0.0, 1.0, 0.0)), hash(cell + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float high = mix(mix(hash(cell + vec3(0.0, 0.0, 1.0)), hash(cell + vec3(1.0, 0.0, 1.0)), f.x), mix(hash(cell + vec3(0.0, 1.0, 1.0)), hash(cell + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(low, high, f.z);
}

float fbm(vec3 p) {
	return noise(p) * 0.52 + noise(p * 2.03 + 7.1) * 0.27 + noise(p * 4.1 + 3.7) * 0.14 + noise(p * 8.3) * 0.07;
}

// Painted steps with a narrow soft edge, as everywhere in the game.
float paint(float value, float from) {
	return 0.34 * smoothstep(from, from + 0.035, value) + 0.33 * smoothstep(from + 0.085, from + 0.115, value) + 0.33 * smoothstep(from + 0.17, from + 0.20, value);
}

// Two clouds of light that fold into each other, and how thick they are.
vec4 get_nebula(vec3 way) {
	vec3 at = way * 1.7 + vec3(TIME * 0.004, 0.0, -TIME * 0.003);
	vec3 bend = vec3(noise(at * 1.4 + 3.0), noise(at * 1.4 + 17.0), noise(at * 1.4 + 41.0));
	// The river of light that crosses the sky, thickest around the way down.
	float band = exp(-pow(dot(way, normalize(vec3(0.50, 0.74, 0.30))) * 2.3, 2.0));
	float under = smoothstep(-0.05, -0.75, way.y);
	float first = fbm(at + bend * 1.5) + band * 0.16 + under * 0.10;
	float second = fbm(at * 1.6 - bend * 1.2 + 11.0) + band * 0.10 + under * 0.05;
	float edge = 0.72 - clouds * 0.22;
	float a = paint(first, edge);
	float b = paint(second, edge + 0.03);
	vec3 color = cloud_color * a * (0.65 + 0.5 * first) + ridge_color * b * (0.6 + 0.5 * second);
	color += mix(cloud_color, vec3(1.0), 0.35) * smoothstep(edge + 0.20, edge + 0.42, first) * 0.28;
	// Dark lanes in front of the light.
	float lane = smoothstep(0.54, 0.60, fbm(at * 1.3 + bend * 2.2 + 29.0)) * band;
	color *= 1.0 - 0.55 * lane;
	return vec4(color, max(a, b));
}

// A layer of small stars. `count` is how fine its net is.
vec3 get_stars(vec3 way, float count, float share) {
	vec3 cell = floor(way * count);
	float lucky = hash(cell);
	float twinkle = 0.65 + 0.35 * sin(TIME * (0.7 + lucky * 2.0) + lucky * 90.0);
	float gap = length(fract(way * count) - 0.5);
	vec3 tint = mix(vec3(0.72, 0.84, 1.0), vec3(1.0, 0.86, 0.72), hash(cell + 5.0));
	return tint * step(1.0 - share, lucky) * smoothstep(0.36, 0.08, gap) * twinkle;
}

// A few large stars with four rays.
vec3 get_bright_stars(vec3 way) {
	vec3 size = abs(way);
	vec2 at = way.xy / way.z;
	float face = 1.0 + sign(way.z);
	if (size.x > size.y && size.x > size.z) {
		at = way.zy / way.x;
		face = 5.0 + sign(way.x);
	} else if (size.y > size.z) {
		at = way.xz / way.y;
		face = 9.0 + sign(way.y);
	}
	at *= 6.5;
	vec3 cell = vec3(floor(at), face);
	float lucky = hash(cell);
	if (lucky < 0.62) {
		return vec3(0.0);
	}
	vec2 gap = fract(at) - 0.5 - 0.5 * (vec2(hash(cell + 3.0), hash(cell + 9.0)) - 0.5);
	float large = 0.5 + 0.9 * hash(cell + 14.0);
	gap = abs(gap) / large;
	float beat = 0.8 + 0.2 * sin(TIME * 1.1 + lucky * 60.0);
	float rays = exp(-gap.x * 95.0 - gap.y * 13.0) + exp(-gap.y * 95.0 - gap.x * 13.0);
	float core = smoothstep(0.034, 0.012, length(gap));
	return mix(vec3(0.70, 0.88, 1.0), vec3(1.0, 0.88, 0.70), step(0.86, lucky)) * (core * 1.3 + rays * 0.8 * beat);
}

// The stars drawn out into circles around a point above the way down.
vec3 get_trails(vec3 way, vec2 to_exit) {
	vec3 pole = normalize(vec3(to_exit.x, 0.52, to_exit.y));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), pole));
	float out_from = acos(clamp(dot(way, pole), -1.0, 1.0)) * 62.0;
	float around = atan(dot(way, cross(pole, side)), dot(way, side)) / 6.28318 + 0.5;
	vec3 result = vec3(0.0);
	for (int n = 0; n < 2; n++) {
		float ring = floor(out_from + float(n) * 0.5) + float(n) * 200.0;
		float own = hash(vec3(ring, 2.0, 7.0));
		float along = fract(around * 2.0 + own * 9.0 + TIME * 0.006);
		float long = 0.12 + 0.42 * hash(vec3(ring, 8.0, 1.0));
		float line = smoothstep(0.24, 0.10, abs(fract(out_from + float(n) * 0.5) - 0.5));
		float arc = smoothstep(0.0, 0.03, along) * smoothstep(long, long * 0.4, along);
		result += mix(vec3(0.75, 0.86, 1.0), vec3(1.0, 0.82, 0.55), own) * line * arc * (0.25 + 0.75 * own * own);
	}
	return result;
}

vec2 turn(vec2 at, float angle) {
	return vec2(at.x * cos(angle) - at.y * sin(angle), at.x * sin(angle) + at.y * cos(angle));
}

// A pale moon that came apart. The slices hang beside each other, and what
// glows inside shows where they broke. a is how much it covers.
vec4 get_moon(vec3 way) {
	vec2 flat_sun = normalize(sun_way.xz + vec2(0.0001));
	vec3 front = normalize(vec3(flat_sun.x, MOON_HEIGHT, flat_sun.y));
	float ahead = dot(way, front);
	if (ahead < 0.55) {
		return vec4(0.0);
	}
	vec3 side = normalize(cross(front, vec3(0.0, 1.0, 0.0)));
	vec2 at = vec2(dot(way, side), dot(way, cross(side, front))) / ahead / MOON_SIZE;
	float mirror = sign(flat_sun.x + 0.0001);
	at.x *= mirror;
	vec2 split = normalize(vec2(0.82, 0.57));
	vec2 across = vec2(-split.y, split.x);
	vec4 result = vec4(0.0);
	float borders[5] = {-9.0, 0.20, 0.50, 0.74, 9.0};
	float gaps[4] = {0.0, 0.11, 0.27, 0.50};
	float slips[4] = {0.0, -0.05, 0.08, -0.12};
	float turns[4] = {0.0, 0.05, -0.12, 0.26};
	for (int n = 0; n < 4; n++) {
		float breath = 1.0 + 0.05 * sin(TIME * 0.15 + float(n));
		vec2 q = turn(at - split * gaps[n] * breath - across * slips[n], turns[n]);
		float far = length(q);
		float along = dot(q, across);
		float cut = dot(q, split) + 0.10 * (noise(vec3(along * 3.0, float(n) * 0.0, 4.0)) - 0.5) + 0.07 * (noise(vec3(along * 11.0, 2.0, 1.0)) - 0.5);
		if (far > 1.0 || cut < borders[n] || cut > borders[n + 1]) {
			continue;
		}
		vec3 normal = vec3(q, sqrt(max(1.0 - far * far, 0.0)));
		float lit = dot(normal, normalize(vec3(-0.62, 0.34, 0.50)));
		float seas = noise(vec3(q * 2.3, 1.0)) * 0.6 + noise(vec3(q * 5.1, 9.0)) * 0.3 + noise(vec3(q * 11.0, 5.0)) * 0.1;
		vec3 ground = mix(vec3(0.70, 0.68, 0.86), vec3(0.50, 0.46, 0.74), smoothstep(0.50, 0.52, seas));
		ground = mix(ground, vec3(0.86, 0.82, 0.92), smoothstep(0.35, 0.33, seas));
		vec3 shade = mix(high_color * 1.2, far_color, 0.55);
		vec3 color = mix(shade, mix(shade, ground, 0.55), smoothstep(-0.12, -0.10, lit));
		color = mix(color, ground, smoothstep(0.10, 0.12, lit));
		// The light inside, along the edges where it broke.
		float inside = 9.0;
		if (n > 0) {
			inside = min(inside, cut - borders[n]);
		}
		if (n < 3) {
			inside = min(inside, borders[n + 1] - cut);
		}
		color = mix(color, warm_color * 1.05, smoothstep(0.045, 0.030, inside) * 0.9);
		color += warm_color * 0.35 * exp(-max(inside, 0.0) * 16.0);
		result = vec4(color, 1.0);
	}
	// Splinters that drift away from it.
	vec2 dust = turn(at, -0.61) * 7.0;
	vec2 cell = floor(dust);
	float lucky = hash(vec3(cell, 3.0));
	float reach = smoothstep(2.0, 7.0, dust.x) * smoothstep(15.0, 9.0, dust.x) * smoothstep(6.5, 2.0, abs(dust.y + 0.6));
	vec2 off = fract(dust) - 0.5 - 0.4 * (vec2(hash(vec3(cell, 5.0)), hash(vec3(cell, 8.0))) - 0.5);
	off = turn(off, lucky * 6.0) * vec2(1.0, 1.6);
	float stone = step(abs(off.x) + abs(off.y), 0.10 + 0.22 * hash(vec3(cell, 12.0))) * step(1.0 - 0.62 * reach, lucky);
	if (result.a < 0.5 && stone > 0.5) {
		result = vec4(mix(vec3(0.62, 0.58, 0.80), high_color * 2.0, step(0.0, off.x + off.y)), 1.0);
	}
	if (result.a < 0.5) {
		result = vec4(sun_color * 0.30 * exp(-max(length(at) - 1.0, 0.0) * 3.4), 0.0);
	}
	return result;
}

vec3 get_meteors(vec3 way, vec2 to_exit) {
	vec2 at = vec2(atan(dot(way.xz, vec2(-to_exit.y, to_exit.x)), dot(way.xz, to_exit)), asin(clamp(way.y, -1.0, 1.0)));
	vec3 result = vec3(0.0);
	for (int n = 0; n < 7; n++) {
		float clock = TIME * 0.55 + float(n) * 0.371;
		float round_now = floor(clock);
		float age = fract(clock);
		vec2 start = vec2(hash(vec3(round_now, float(n), 1.0)) * 3.4 - 1.5, 0.35 + 0.85 * hash(vec3(round_now, float(n), 2.0)));
		vec2 fall = normalize(vec2(-0.55, -0.75));
		vec2 head = start + fall * age * 1.5;
		vec2 off = at - head;
		float behind = -dot(off, fall);
		float aside = abs(dot(off, vec2(-fall.y, fall.x)));
		float tail = smoothstep(0.42, 0.0, behind) * step(0.0, behind);
		result += vec3(1.0, 0.86, 0.95) * tail * smoothstep(0.009 * (0.3 + tail), 0.0, aside) * (1.0 - age * age) * 1.4;
	}
	return result;
}

void sky() {
	vec3 way = normalize(EYEDIR);
	vec2 flat_way = normalize(way.xz + vec2(0.0001));
	vec2 to_exit = normalize(way_down.xz - POSITION.xz + vec2(0.0001));
	float toward = dot(flat_way, to_exit);
	vec3 haze = mix(far_color, mist_color, smoothstep(-0.9, 0.5, toward));
	float warmth = smoothstep(0.80, 1.0, toward) * smoothstep(0.34, 0.0, abs(way.y - 0.03));
	vec3 low = mix(haze, haze * 0.75 + warm_color * vec3(0.62, 0.36, 0.42), warmth);
	// Bright around the horizon, dark overhead and in the depth below.
	vec3 color = mix(low, high_color, smoothstep(0.0, 0.62, way.y));
	color = mix(color, mix(high_color * 0.8, far_color, 0.35), smoothstep(0.0, -0.70, way.y));
	if (AT_CUBEMAP_PASS) {
		color = mix(color, shift_color * 0.30, shift * 0.40);
		COLOR = mix(color, doom_color * (0.35 + dot(color, vec3(0.3, 0.55, 0.15)) * 1.4), doom);
	} else if (AT_HALF_RES_PASS) {
		vec4 nebula = get_nebula(way);
		COLOR = nebula.rgb;
		ALPHA = nebula.a;
	} else {
		vec4 nebula = HALF_RES_COLOR;
		float light = dot(nebula.rgb, vec3(0.3, 0.5, 0.2));
		vec3 cloud = mix(nebula.rgb, shift_color * light * 1.9, shift * 0.75);
		color = mix(color, shift_color * 0.26, shift * 0.34);
		color += cloud * 0.62;
		if (lift > 0.0) {
			float across = atan(way.z, way.x);
			float fold = noise(vec3(across * 3.0, way.y * 1.6 - TIME * 0.35, TIME * 0.1));
			float curtain = noise(vec3(across * 26.0 + fold * 5.0, way.y * 0.8 - TIME * 0.5, 3.0));
			color += shift_color * pow(curtain, 2.6) * 0.95 * lift * smoothstep(-0.35, 0.10, way.y) * smoothstep(0.85, 0.15, way.y) * (0.4 + 0.6 * fold);
		}
		vec3 dots = get_stars(way, 210.0, 0.085) * 0.55 + get_stars(way, 118.0, 0.030) + get_bright_stars(way);
		color += dots * stars * (1.0 - trails) * (1.0 - 0.35 * nebula.a);
		if (trails > 0.0) {
			color += get_trails(way, to_exit) * trails;
		}
		if (meteors > 0.0) {
			color += get_meteors(way, to_exit) * meteors;
		}
		vec4 moon = get_moon(way);
		color = mix(color + moon.rgb * (1.0 - moon.a), mix(moon.rgb, moon.rgb * shift_color * 1.2, shift * 0.35), moon.a);
		float bright = dot(color, vec3(0.3, 0.55, 0.15));
		COLOR = mix(color, doom_color * (0.35 + bright * 1.4), doom);
	}
}
