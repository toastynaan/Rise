// The body of a storm: a low cloud of driven snow, torn into long banks along the wind.
// The mesh is a box, and the cloud inside it is measured along each line of sight, so it
// has real depth and covers what stands in it. It is painted in bands with hard
// borders, or it would look like fog. Its node must not be scaled. The wind
// blows along -Z, or around the middle when the storm is closed. See snow_cloud.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;

instance uniform float radius = 3.5;
instance uniform float strength = 0.0;
instance uniform float is_closed = 0.0;
instance uniform float is_red = 0.0;
instance uniform float own = 0.0;

// As in snow_cloud.gd.
const float TALL = 2.4;
const float LONG = 1.3;
const int STEPS = 8;
// The crowd must stay readable through it.
const float MOST = 0.64;
// Meters in front of the camera that stay clear.
const float CLEAR = 2.5;

vec3 get_size() {
	return vec3(radius, TALL, radius * mix(LONG, 1.0, is_closed));
}

float get_snow(vec3 p) {
	vec3 q = p / get_size();
	float body = clamp(1.0 - dot(q, q), 0.0, 1.0);
	float broad;
	float fine;
	if (is_closed > 0.5) {
		float far = length(p.xz);
		vec2 ring = turned(-TIME * 2.4) * p.xz / max(far, 0.01);
		broad = paint_noise(ring * 2.3 + vec2(far * 1.5 + p.y * 1.6, own * 9.0));
		fine = paint_noise(ring * 4.0 + vec2(far * 3.2 - p.y * 3.0, own * 5.0));
		body *= smoothstep(0.32, 0.62, far / radius);
	} else {
		float lane = p.x + sin(p.z * 0.6 + own * 9.0) * 0.35;
		broad = paint_noise(vec2(p.z * 0.40 + TIME * 3.4, lane * 1.3 + p.y * 1.8 + own * 9.0));
		fine = paint_noise(vec2(p.z * 0.80 + TIME * 7.0, lane * 3.1 - p.y * 3.4 + own * 5.0));
	}
	float torn = smoothstep(0.50, 0.70, broad * 0.68 + fine * 0.32 + body * 0.10);
	return sqrt(body) * torn * exp(-max(p.y, 0.0) * 0.55);
}

void fragment() {
	mat3 to_box = transpose(mat3(MODEL_MATRIX));
	vec3 far_side = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 from = to_box * (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
	vec3 look = to_box * normalize(far_side - CAMERA_POSITION_WORLD);
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	float solid = length(seen.xyz / seen.w);
	// Where the line of sight goes into the cloud and out of it.
	vec3 q = from / get_size();
	vec3 w = look / get_size();
	float a = dot(w, w);
	float b = dot(q, w);
	float inside = b * b - a * (dot(q, q) - 1.0);
	float enters = max((-b - sqrt(max(inside, 0.0))) / a, CLEAR);
	float leaves = min((-b + sqrt(max(inside, 0.0))) / a, solid);
	if (inside <= 0.0 || leaves <= enters) {
		discard;
	}
	float gap = (leaves - enters) / float(STEPS);
	float snow = 0.0;
	float high = 0.0;
	for (int n = 0; n < STEPS; n++) {
		vec3 p = from + look * (enters + gap * (float(n) + 0.5));
		float here = get_snow(p);
		snow += here;
		high += here * p.y;
	}
	// A bigger storm is not thicker, or nobody could see into it.
	float thick = (1.0 - exp(-snow * gap * 0.95 * min(3.5 / radius, 1.0))) * strength;
	float lit = clamp(high / max(snow, 0.01) * 0.6 + thick * 0.5, 0.0, 1.0);
	float bank = hard(0.17, thick);
	float heart = hard(0.46, thick);
	vec3 shade = mix(vec3(0.20, 0.50, 0.90), vec3(0.34, 0.01, 0.04), is_red);
	vec3 middle = mix(vec3(0.55, 0.82, 1.0), vec3(0.62, 0.05, 0.08), is_red);
	vec3 light = mix(vec3(0.94, 0.99, 1.0), vec3(0.90, 0.16, 0.16), is_red);
	vec3 tone = mix(shade, middle, max(bank, smoothstep(0.2, 0.6, lit)));
	tone = mix(tone, light, heart);
	float cover = min(thick * 0.7 + bank * 0.20 + heart * 0.22, MOST);
	ALBEDO = tone * cover;
	ALPHA = cover;
	PREMUL_ALPHA_FACTOR = 1.0;
}
