// A mouth torn in the floor, drawn on a flat sheet that lies on it. For
// every pixel the shader follows the view ray down and paints the wall or the
// burning blood at the bottom, so it looks deep. Used by HellMaw.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

// Half the length and half the width of the mouth, in meters.
uniform vec2 half_size = vec2(3.0, 1.2);
uniform float depth = 1.8;
// How bright the blood below burns, and how high it has risen (0 to 1).
uniform float heat = 0.5;
uniform float level = 0.0;
uniform vec3 deep_color : source_color = vec3(0.3, 0.0, 0.01);
uniform vec3 mid_color : source_color = vec3(1.0, 0.1, 0.03);
uniform vec3 core_color : source_color = vec3(1.0, 0.72, 0.3);

varying vec3 rest;
varying vec3 eye;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// Below 0 inside the mouth.
float outside(vec2 p) {
	float along = p.x / half_size.x;
	float lip = half_size.y * max(1.0 - along * along, 0.0);
	lip *= 0.75 + 0.5 * noise(vec2(p.x * 2.6, sign(p.y) * 5.0)) + 0.25 * noise(vec2(p.x * 8.0, sign(p.y) * 9.0));
	return abs(p.y) - lip;
}

void vertex() {
	rest = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec2 p = rest.xz;
	float edge = outside(p);
	if (edge > 0.12 || abs(p.x) > half_size.x) {
		discard;
	}
	if (edge > 0.0) {
		// The torn lip glows from below.
		ALBEDO = mix(mix(core_color, mid_color, 0.35) * (0.5 + heat * 0.6), vec3(0.09, 0.01, 0.012), hard(0.05, edge));
	} else {
		vec3 ray = normalize(rest - eye);
		float down = depth * (1.0 - level * 0.85);
		vec2 low = p + ray.xz * down / max(-ray.y, 0.05);
		float wall = hard(0.02, outside(low));
		vec2 flow = low + vec2(0.0, TIME * 0.5);
		float churn = noise(flow * 2.2 + noise(low * 3.0 - TIME * 0.6) * 1.5) * 0.65 + noise(flow * 6.0 - TIME * 0.9) * 0.35;
		vec3 blood = mix(deep_color, mid_color, hard(0.42, churn));
		blood = mix(blood, core_color, hard(0.63, churn)) * (0.45 + heat);
		vec3 stone = mix(vec3(0.05, 0.02, 0.02), mid_color * 0.55 * heat, hard(-0.35, edge * -1.0 - 0.6));
		stone += mid_color * 0.12 * heat;
		ALBEDO = mix(blood, stone, wall);
	}
}
