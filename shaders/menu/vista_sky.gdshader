// The sky behind the main menu: deep blue above, heaps of white cloud low down,
// thin streaks high up, and blue mountains at its foot. Used by Vista.
shader_type sky;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 high_color : source_color = vec3(0.15, 0.31, 0.80);
uniform vec3 low_color : source_color = vec3(0.56, 0.74, 1.0);
uniform vec3 cloud_color : source_color = vec3(0.95, 0.96, 1.0);
uniform vec3 cloud_shade : source_color = vec3(0.52, 0.64, 0.96);
uniform vec3 ridge_color : source_color = vec3(0.33, 0.47, 0.86);

float puffs(vec2 p) {
	float total = 0.0;
	float share = 0.55;
	for (int n = 0; n < 5; n++) {
		total += share * (1.0 - abs(paint_noise(p) * 2.0 - 1.0));
		p = p * 2.07 + 4.1;
		share *= 0.5;
	}
	return total;
}

// How thick the clouds are here. They stand on `foot` and grow upward.
float heap(vec2 at, float foot) {
	float large = paint_noise(at * vec2(2.2, 1.6) + 7.3) * 0.75 + paint_noise(at * vec2(5.1, 4.0) + 1.7) * 0.25;
	return large + (puffs(at * vec2(6.0, 8.0)) - 0.6) * 0.34 - abs(at.y - foot) * 1.35;
}

float ridge(float x, float luck, float rate) {
	return paint_noise(vec2(x * rate, luck)) * 0.65 + paint_noise(vec2(x * rate * 3.3, luck + 4.0)) * 0.25 + paint_noise(vec2(x * rate * 9.0, luck + 8.0)) * 0.10;
}

void sky() {
	vec3 way = normalize(EYEDIR);
	// Flat coordinates in front of the camera, which never turns far.
	vec2 at = way.xy / max(-way.z, 0.12);
	vec3 color = mix(low_color, high_color, smoothstep(0.0, 0.50, way.y));
	// Streaks that the wind has drawn out.
	vec2 drawn = vec2(at.x * 1.3 + at.y * 1.6 - TIME * 0.003, at.y * 9.0 - at.x * 2.2);
	float streak = paint_noise(drawn * 1.4) * 0.6 + paint_noise(drawn * vec2(2.6, 3.4)) * 0.4;
	color = mix(color, cloud_color, smoothstep(0.58, 0.82, streak) * smoothstep(0.10, 0.30, at.y) * 0.42);
	for (int n = 0; n < 2; n++) {
		float row = float(n);
		vec2 moved = at * mix(1.0, 0.72, row) + vec2(row * 3.7 - TIME * mix(0.0012, 0.0024, row), 0.0);
		float foot = mix(0.13, 0.15, row);
		float here = heap(moved, foot);
		float cover = smoothstep(0.500, 0.515, here);
		// Lit from above and from the left.
		float dip = here - heap(moved + vec2(-0.016, 0.026), foot);
		float lit = 0.16 + 0.42 * smoothstep(-0.02, 0.00, dip) + 0.42 * smoothstep(0.035, 0.055, dip);
		vec3 cloud = mix(cloud_shade, cloud_color, lit);
		cloud = mix(cloud, low_color, (1.0 - smoothstep(0.0, 0.16, at.y)) * 0.65);
		color = mix(color, cloud, cover * mix(0.75, 0.96, row));
	}
	color = mix(color, mix(ridge_color, low_color, 0.55), step(at.y, ridge(at.x, 3.0, 2.3) * 0.17 - 0.03));
	color = mix(color, mix(ridge_color, low_color, 0.28), step(at.y, ridge(at.x, 9.0, 3.1) * 0.13 - 0.045));
	COLOR = mix(color, low_color, 1.0 - smoothstep(-0.10, 0.05, at.y));
}
