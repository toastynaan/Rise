// The evening sky of the Forgotten Kingdom: gold where the sun stands, teal
// above, long flat clouds with a lit edge, and two rows of far mountains. It
// takes the same colours as world_sky.gdshader. The haze takes its colour from
// here. Used by WorldWeather through the mood.
shader_type sky;

#include "res://shaders/flat_noise.gdshaderinc"

uniform vec3 high_color : source_color = vec3(0.2, 0.45, 0.6);
uniform vec3 mist_color : source_color = vec3(0.6, 0.8, 0.76);
uniform vec3 far_color : source_color = vec3(0.9, 0.78, 0.56);
uniform vec3 warm_color : source_color = vec3(1.0, 0.8, 0.5);
uniform vec3 ridge_color : source_color = vec3(0.4, 0.6, 0.62);
uniform float ridge_height = 0.3;
uniform float ridge_sharpness = 0.4;
uniform vec3 cloud_color : source_color = vec3(1.0, 0.9, 0.76);
uniform float clouds = 0.4;
uniform float stars = 0.0;
uniform vec3 sun_color : source_color = vec3(1.0);
uniform vec3 sun_way = vec3(-0.5, 0.5, 0.6);
uniform vec3 way_down = vec3(0.0, 0.0, -112.0);
uniform vec3 doom_color : source_color = vec3(0.50, 0.10, 0.06);
uniform float doom = 0.0;

// The top of a row of mountains, as seen from the middle: broad shoulders with
// sharp peaks on them. Noise folded in the middle has a crease there.
float mountains(vec2 around, float size, float own) {
	float wide = flat_noise(around * size + own);
	float peak = 1.0 - abs(flat_noise(around * size * 2.3 + own * 2.0) * 2.0 - 1.0);
	float fine = 1.0 - abs(flat_noise(around * size * 7.0 + own) * 2.0 - 1.0);
	return 0.12 + wide * 0.42 + peak * peak * 0.36 * (0.4 + ridge_sharpness) + fine * 0.10 * ridge_sharpness;
}

void sky() {
	vec3 way = normalize(EYEDIR);
	vec2 flat_way = normalize(way.xz + vec2(0.0001));
	vec3 to_sun = normalize(sun_way);
	float height = max(way.y, 0.0);
	float sunny = dot(flat_way, normalize(to_sun.xz)) * 0.5 + 0.5;
	vec2 to_exit = normalize(way_down.xz - POSITION.xz + vec2(0.0001));
	// The palace stands before a golden sky, wherever the sun is.
	float toward = smoothstep(0.45, 1.0, dot(flat_way, to_exit));

	vec3 haze = mix(mist_color, far_color, smoothstep(0.25, 0.95, sunny));
	vec3 low = mix(haze, warm_color, max(pow(sunny, 4.0) * 0.9, toward * 0.8) * (1.0 - smoothstep(0.02, 0.40, height)));
	vec3 color = mix(low, high_color, smoothstep(0.02, 0.62, height + 0.05 * (1.0 - sunny)));
	if (!AT_CUBEMAP_PASS) {
		// Clouds lie flat, so they get narrow toward the horizon.
		vec2 at = way.xz / (height + 0.16);
		vec2 drift = vec2(TIME * 0.006, TIME * 0.002);
		vec2 long_way = vec2(dot(at, vec2(0.94, 0.34)) * 0.34, dot(at, vec2(-0.34, 0.94)) * 1.25);
		float heap = flat_noise(long_way + drift) * 0.62 + flat_noise(long_way * vec2(2.7, 2.3) + drift * 2.0 + 7.0) * 0.27 + flat_noise(long_way * 6.3 + 3.0) * 0.11;
		float edge = 0.84 - clouds * 0.42;
		float seen = smoothstep(0.03, 0.16, height);
		vec3 lit = mix(cloud_color * 1.12, warm_color * 1.2, max(pow(sunny, 4.0) * 0.8, toward * 0.35));
		vec3 shade = mix(mix(haze, high_color, 0.25), cloud_color, 0.62);
		color = mix(color, mix(color, lit, 0.35), smoothstep(edge - 0.07, edge - 0.05, heap) * seen);
		color = mix(color, lit, smoothstep(edge, edge + 0.012, heap) * seen * 0.92);
		color = mix(color, shade, smoothstep(edge + 0.10, edge + 0.115, heap) * seen * 0.75);

		float near_sun = dot(way, to_sun);
		color += sun_color * (0.10 * smoothstep(0.93, 0.935, near_sun) + 0.12 * smoothstep(0.980, 0.982, near_sun) + 0.10 * pow(max(near_sun, 0.0), 8.0));
		color = mix(color, vec3(1.0, 0.95, 0.82) * 1.5, smoothstep(0.9965, 0.9970, near_sun));

		vec2 around = flat_way * 2.2;
		vec3 behind = mix(haze, warm_color, max(pow(sunny, 5.0) * 0.6, toward * 0.5));
		color = mix(color, mix(behind, ridge_color, 0.30), step(way.y, mountains(around, 1.0, 3.0) * ridge_height));
		color = mix(color, mix(behind, ridge_color, 0.58), step(way.y, mountains(around, 1.7, 11.0) * ridge_height * 0.62));
		color = mix(color, haze, (1.0 - smoothstep(-0.02, 0.07, way.y)) * 0.7);
	}
	float light = dot(color, vec3(0.3, 0.55, 0.15));
	COLOR = mix(color, doom_color * (0.35 + light * 1.5), doom);
}
