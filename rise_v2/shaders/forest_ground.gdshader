// The forest floor: dark earth, moss, fallen needles, and worn paths taken
// from a map. The river is cut out of it. Used by ForestGround.
shader_type spatial;

#include "res://shaders/river_line.gdshaderinc"

// Red is path, green is bare ground around a place.
uniform sampler2D paths : filter_linear, repeat_disable;
uniform float map_size = 240.0;
uniform vec3 earth_color : source_color = vec3(0.17, 0.145, 0.12);
uniform vec3 moss_color : source_color = vec3(0.125, 0.215, 0.1);
uniform vec3 needle_color : source_color = vec3(0.28, 0.17, 0.1);
uniform vec3 path_color : source_color = vec3(0.31, 0.262, 0.2);

varying vec3 place;
varying vec3 up;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
}

void fragment() {
	vec2 at = place.xz;
	float gap = river_gap(at);
	if (gap < RIVER_HALF_WIDTH) {
		discard;
	}
	vec2 worn = texture(paths, at / map_size + 0.5).rg;
	float grain = noise(at * 6.0) * 0.55 + noise(at * 19.0) * 0.45;
	float wide = noise(at * 0.13) * 0.6 + noise(at * 0.5) * 0.4;
	vec3 color = mix(earth_color, moss_color, smoothstep(0.35, 0.65, wide));
	color = mix(color, needle_color, smoothstep(0.62, 0.8, noise(at * 1.7 + 20.0)) * 0.55);
	float path = smoothstep(0.25, 0.75, max(worn.r, worn.g * 0.8) + (noise(at * 1.6) - 0.5) * 0.45);
	color = mix(color, path_color, path);
	// Steep ground is worn bare in streaks that run down it. It shows where
	// a slide will be fast.
	vec2 down = normalize(up.xz + vec2(0.0001));
	float streak = noise(vec2(dot(at, vec2(-down.y, down.x)) * 2.6, dot(at, down) * 0.35));
	float steep = smoothstep(0.2, 0.42, length(up.xz));
	color = mix(color, needle_color * 1.15, steep * (0.35 + 0.5 * streak) * (1.0 - path * 0.6));
	// Wet mud along the water.
	float mud = 1.0 - smoothstep(0.0, 3.0, gap - RIVER_HALF_WIDTH + (noise(at) - 0.5) * 1.6);
	color = mix(color, earth_color * 0.55, mud * 0.8);
	ALBEDO = color * (0.55 + 0.9 * grain);
	ROUGHNESS = mix(0.96, 0.4, mud);
	SPECULAR = 0.25;
	vec2 bump = vec2(noise(at * 7.0 + 3.0), noise(at * 7.0 + 11.0)) - 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(normalize(up) + vec3(bump.x * 0.5, 0.0, bump.y * 0.5)), 0.0)).xyz);
}
