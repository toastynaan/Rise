// One streak of wind, or one flake of snow, that flies with the wind: along -Z of its
// node, or around the middle when the storm is closed. Each one is a strip that is
// bent here and turned to the camera. When it comes to the end of the storm it starts
// again behind it. A broad one is a banner of snow, torn into strands. Made for a
// MultiMesh. See snow_wind.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

instance uniform float radius = 3.5;
// 0 to 1. The streaks thin out one by one.
instance uniform float strength = 0.0;
instance uniform float is_closed = 0.0;
// Length and width of one, and how high they fly, in meters.
instance uniform vec3 measure = vec3(3.0, 0.1, 2.6);
instance uniform float is_red = 0.0;

// How far the storm reaches ahead and back, in radii.
const float LONG = 1.5;
// Where the streaks of a closed storm turn, in radii.
const float EYE = 0.45;

// Broader than this is a banner.
const float BROAD = 0.25;

varying float across;
varying vec2 strip;
varying float own;

// A place in the wind. `along` is in meters with the wind.
vec3 get_place(float along, float lane, float height, float seed) {
	float sway = sin(along * 0.62 + seed * 21.0 + TIME * 0.8) * 0.28 + sin(along * 0.27 + seed * 9.0) * 0.42;
	float lift = height + sin(along * 0.5 + seed * 31.0) * 0.14 * (0.4 + height);
	if (is_closed > 0.5) {
		float far = radius * mix(EYE, 1.05, abs(lane)) + sway * 0.4;
		float angle = along / (radius * 0.75);
		return vec3(sin(angle) * far, lift, -cos(angle) * far);
	}
	return vec3(lane * radius + sway, lift, -along);
}

void vertex() {
	vec4 luck = INSTANCE_CUSTOM;
	own = luck.w;
	float lane = luck.x * 2.0 - 1.0;
	float height = 0.12 + measure.y * 0.5 + pow(luck.y, 1.7) * measure.z;
	float loop = is_closed > 0.5 ? TAU * radius * 0.75 : radius * LONG * 2.0;
	float pace = mix(5.0, 11.0, luck.w);
	float head = (fract(luck.z + TIME * pace / loop) - 0.5) * loop;
	float along = head - (1.0 - UV.x) * measure.x * mix(0.55, 1.2, luck.z);
	vec3 place = get_place(along, lane, height, luck.w);
	vec3 ahead = get_place(along + 0.08, lane, height, luck.w) - place;
	vec3 eye = transpose(mat3(MODEL_MATRIX)) * (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
	vec3 side = normalize(cross(ahead, eye - place));
	// Thin behind and pointed in front.
	float wide = pow(UV.x, 0.8) * smoothstep(1.0, 0.84, UV.x);
	wide *= mix(1.0 - smoothstep(0.75, LONG, length(place.xz) / radius), 1.0, is_closed);
	wide *= smoothstep(luck.x * 0.6, luck.x * 0.6 + 0.4, strength);
	wide *= smoothstep(1.6, 4.0, distance(eye, place));
	across = UV.y * 2.0 - 1.0;
	strip = vec2(along, across * measure.y);
	VERTEX = place + side * across * 0.5 * measure.y * mix(0.5, 1.3, luck.w) * wide;
}

void fragment() {
	vec3 border = mix(vec3(0.30, 0.66, 0.96), vec3(0.45, 0.01, 0.03), is_red);
	vec3 heart = mix(vec3(0.92, 0.98, 1.0) * 1.15, vec3(0.95, 0.16, 0.16), is_red);
	float cover = mix(0.55, 0.95, own);
	float heat = 1.0 - abs(across);
	if (measure.y > BROAD) {
		float strands = paint_noise(vec2(strip.x * 0.45 - TIME * 2.5, strip.y * 7.0 + own * 40.0));
		heat = heat * 0.75 + strands - 0.62;
		cover = hard(0.0, heat) * 0.78;
	}
	ALBEDO = mix(border, heart, hard(0.34, heat)) * cover;
	ALPHA = cover;
	PREMUL_ALPHA_FACTOR = 1.0;
}
