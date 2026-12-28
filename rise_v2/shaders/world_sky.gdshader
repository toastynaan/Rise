// The far view of the worlds below the forest: a flat gradient, a warm glow
// over the way down, two rows of far shapes along the horizon, and stars or
// slow clouds if the world has them. The haze takes its colour from here.
// Used by WorldWeather with the colours of a WorldMood.
shader_type sky;

uniform vec3 high_color : source_color = vec3(0.05, 0.08, 0.16);
uniform vec3 mist_color : source_color = vec3(0.20, 0.42, 0.50);
uniform vec3 far_color : source_color = vec3(0.18, 0.20, 0.34);
uniform vec3 warm_color : source_color = vec3(1.0, 0.62, 0.32);
uniform vec3 ridge_color : source_color = vec3(0.08, 0.10, 0.16);
uniform float ridge_height = 0.3;
uniform float ridge_sharpness = 0.4;
uniform vec3 cloud_color : source_color = vec3(0.4, 0.4, 0.55);
uniform float clouds = 0.0;
uniform float stars = 0.0;
uniform vec3 sun_color : source_color = vec3(1.0);
uniform vec3 sun_way = vec3(-0.5, 0.5, 0.6);
uniform vec3 way_down = vec3(0.0, 0.0, -112.0);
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

// The top edge of a row of far shapes. `around` goes once around from 0 to 1.
float ridge(float around, float count, float own) {
	float spot = around * count;
	float mine = floor(spot);
	float across = fract(spot);
	float here = hash(vec3(mod(mine, count), own, 3.0));
	float next = hash(vec3(mod(mine + 1.0, count), own, 3.0));
	float hills = mix(here, next, across * across * (3.0 - 2.0 * across));
	// Towers with flat tops stand on the hills. Some are narrow, some are gone.
	float width = 0.25 + 0.45 * hash(vec3(mod(mine, count), own, 9.0));
	float tall = hash(vec3(mod(mine, count), own, 13.0));
	float tower = (0.35 + 0.65 * tall) * step(abs(across - 0.5), width * 0.5) * step(0.35, tall);
	return max(hills * (1.0 - 0.55 * ridge_sharpness), tower * ridge_sharpness);
}

void sky() {
	vec3 way = normalize(EYEDIR);
	vec2 flat_way = normalize(way.xz + vec2(0.0001));
	vec2 to_exit = normalize(way_down.xz - POSITION.xz + vec2(0.0001));
	float toward = dot(flat_way, to_exit);
	float height = max(way.y, 0.0);
	vec3 haze = mix(far_color, mist_color, smoothstep(-0.9, 0.35, toward));
	float warmth = smoothstep(0.78, 1.0, toward) * (1.0 - smoothstep(0.0, 0.30, height));
	vec3 low = mix(haze, warm_color, warmth * 0.7);
	vec3 color = mix(low, high_color, smoothstep(0.0, 0.55, height));
	if (!AT_CUBEMAP_PASS) {
		if (stars > 0.0) {
			vec3 cell = floor(way * 90.0);
			float lucky = hash(cell);
			float twinkle = 0.6 + 0.4 * sin(TIME * 1.5 + lucky * 90.0);
			float dot_size = length(fract(way * 90.0) - 0.5);
			color += vec3(0.9, 0.95, 1.0) * step(1.0 - 0.05 * stars, lucky) * smoothstep(0.34, 0.10, dot_size) * twinkle * smoothstep(0.02, 0.25, height);
		}
		if (clouds > 0.0) {
			vec3 at = way * vec3(2.6, 5.4, 2.6) + vec3(TIME * 0.008, 0.0, TIME * 0.004);
			float heap = noise(at) * 0.6 + noise(at * 2.3 + 5.0) * 0.28 + noise(at * 5.1) * 0.12;
			float edge = 0.78 - clouds * 0.42;
			color = mix(color, mix(cloud_color * 0.72, cloud_color, smoothstep(edge + 0.06, edge + 0.075, heap)), smoothstep(edge, edge + 0.015, heap) * smoothstep(0.0, 0.14, height));
		}
		float near_sun = clamp(dot(way, normalize(sun_way)), 0.0, 1.0);
		color += sun_color * 0.16 * pow(near_sun, 20.0);
		float around = atan(way.z, way.x) / 6.28318 + 0.5;
		vec3 behind = mix(haze, warm_color, warmth * 0.5);
		if (ridge_height > 0.0) {
			color = mix(color, mix(behind, ridge_color, 0.35), step(way.y, ridge(around, 46.0, 1.0) * ridge_height * 0.62));
			color = mix(color, mix(behind, ridge_color, 0.68), step(way.y, ridge(around + 0.31, 29.0, 2.0) * ridge_height * 0.40));
		}
	}
	float light = dot(color, vec3(0.3, 0.55, 0.15));
	COLOR = mix(color, doom_color * (0.35 + light * 1.4), doom);
}
