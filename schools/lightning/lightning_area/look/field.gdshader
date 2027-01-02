// The ring of the Lightning Aura. It is projected onto the ground inside a box of
// 2 m, so it follows hills. It is a circle that stretches into a wedge. The shape
// is the same as in lightning_area.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/lightning/shared/electric.gdshaderinc"

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform float radius = 3.4;
// 0 a circle, 1 a wedge that points along -Z.
uniform float stretch = 0.0;
uniform float wedge_length = 2.6;
// Legs and trunks above this height are not painted, in meters.
uniform float grass_height = 0.35;

varying flat vec3 middle;
varying flat vec3 to_x;
varying flat vec3 to_z;
varying flat float half_height;

void vertex() {
	middle = MODEL_MATRIX[3].xyz;
	to_x = normalize(MODEL_MATRIX[0].xyz);
	to_z = normalize(MODEL_MATRIX[2].xyz);
	half_height = length(MODEL_MATRIX[1].xyz);
}

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).r;
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	vec3 world = (INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz;
	vec3 out_by = world - middle;
	vec3 facing = normalize(cross(dFdx(world), dFdy(world)));
	if (abs(out_by.y) > half_height || (out_by.y > grass_height && abs(facing.y) < 0.55)) {
		discard;
	}
	vec2 place = vec2(dot(out_by, to_x), dot(out_by, to_z));
	float ahead = -place.y;
	float circle = length(place) - radius * mix(1.0, 0.6, stretch);
	float far = radius * wedge_length * stretch;
	float wedge = max(max(-ahead, ahead - far), abs(place.x) - (radius * 0.35 + ahead * 0.3));
	float edge = stretch > 0.05 ? min(circle, wedge) : circle;
	float angle = atan(place.y, place.x);
	vec2 round_about = vec2(cos(angle), sin(angle));

	float beat = floor(TIME * 5.0);
	float wobble = (electric_noise(place * 1.9 + beat * 3.1) - 0.5) * 0.2 + (electric_noise(place * 5.5 - beat * 1.7) - 0.5) * 0.1 + (electric_noise(place * 15.0 + beat * 2.3) - 0.5) * 0.05;
	float away = abs(edge + 0.1 + wobble);
	// Some parts of the line are white-hot and thick. They run around the ring.
	float hot = smoothstep(0.5, 0.78, electric_noise(round_about * 2.2 + vec2(TIME * 0.9, -TIME * 0.7)));
	float line = electric_noise(round_about * 9.0 + beat);

	// The glow spills outward in tongues, and a little inward.
	float tongues = electric_noise(round_about * 6.0 + vec2(TIME * 0.6, 0.0)) * 0.7 + electric_noise(round_about * 17.0 - TIME * 0.8) * 0.3;
	float spill = edge > 0.0 ? exp(-edge / (0.12 + 0.55 * tongues)) : exp(edge / 0.3);
	float core = 0.011 + 0.02 * hot * mix(0.5, 1.0, line);
	vec4 done = electric_over(vec4(0.0), ELECTRIC_DEEP, clamp(spill * 0.42, 0.0, 0.42));
	done = electric_over(done, ELECTRIC_MID * 1.4, exp(-away * away / (core * core * 9.0)) * 0.8);
	done = electric_over(done, ELECTRIC_CORE * 2.3, exp(-away * away / (core * core)) * mix(0.35, 1.0, max(line, hot)));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
