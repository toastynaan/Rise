// The night over the forest. Cold mist all around, violet far from the way
// down, and warm light above the way down itself, so that the sky points
// there from anywhere (doc 14, rule 3). Two rows of far hills and trees
// stand in front of it. The mist in the forest takes its colour from here.
// Used by ForestWeather.
shader_type sky;


uniform vec3 high_color : source_color = vec3(0.05, 0.10, 0.20);
uniform vec3 mist_color : source_color = vec3(0.22, 0.56, 0.62);
uniform vec3 far_color : source_color = vec3(0.32, 0.26, 0.52);
uniform vec3 warm_color : source_color = vec3(0.98, 0.62, 0.36);
uniform vec3 moon_color : source_color = vec3(0.86, 0.96, 1.0);
// Where the way down is, and where the moon stands.
uniform vec3 way_down = vec3(0.0, 0.0, -112.0);
uniform vec3 moon_way = vec3(-0.5, 0.5, -0.6);
uniform float brightness = 1.0;
// How bright the mist in the forest is compared to the sky.
uniform float mist_share = 0.62;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(float x) {
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(vec2(floor(x), 1.0)), hash(vec2(floor(x) + 1.0, 1.0)), f);
}

// The height of a row of pointed trees on rolling hills.
float tree_line(float around, float hills, float trees) {
	float tooth = around * 46.0;
	float tip = 1.0 - abs(fract(tooth) * 2.0 - 1.0);
	return noise(around * 2.2) * hills + tip * trees * (0.35 + 0.65 * hash(vec2(floor(tooth), 7.0)));
}

void sky() {
	vec3 way = normalize(EYEDIR);
	vec2 flat_way = normalize(way.xz + vec2(0.0001));
	vec2 to_exit = normalize(way_down.xz - POSITION.xz + vec2(0.0001));
	float toward = dot(flat_way, to_exit);
	float height = max(way.y, 0.0);

	vec3 low = mix(far_color, mist_color, smoothstep(-0.9, 0.35, toward));
	float warmth = smoothstep(0.88, 1.0, toward) * (1.0 - smoothstep(0.08, 0.42, height));
	float glow = smoothstep(0.55, 1.0, toward) * (1.0 - smoothstep(0.0, 0.30, height));
	vec3 cold = low;
	low = mix(low, warm_color, clamp(warmth * 0.75 + glow * 0.12, 0.0, 1.0));
	vec3 color = mix(low, high_color, smoothstep(0.02, 0.50, height));
	if (AT_CUBEMAP_PASS) {
		// What the mist looks like: darker than the sky, and mostly cold.
		color = mix(cold, warm_color, clamp(warmth * 0.55, 0.0, 1.0)) * mist_share;
	}

	if (!AT_CUBEMAP_PASS) {
		vec3 moon = normalize(moon_way);
		float disc = dot(way, moon);
		color = mix(color, moon_color, smoothstep(0.9975, 0.9979, disc));
		color += moon_color * 0.10 * smoothstep(0.985, 0.9852, disc);
		vec2 grid = vec2(atan(way.z, way.x) * 40.0, way.y * 60.0);
		float star = step(0.985, hash(floor(grid))) * step(length(fract(grid) - 0.5), 0.10);
		color += vec3(0.7, 0.85, 0.9) * star * smoothstep(0.3, 0.6, height);
		float around = atan(way.z, way.x) / 6.28318 + 0.5;
		float back = 0.050 + tree_line(around * 1.7 + 0.3, 0.085, 0.022);
		float front = 0.018 + tree_line(around, 0.055, 0.034);
		color = mix(color, mix(low, high_color, 0.42), step(way.y, back));
		color = mix(color, mix(low, high_color, 0.68), step(way.y, front));
	}
	COLOR = color * brightness;
}
