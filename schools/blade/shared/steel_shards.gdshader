// A splinter that flies: long and pointed at both ends, always along its own
// flight and with its broad side to the camera. Used by SteelShards, which packs
// its numbers into the instance transform:
//   MODEL_MATRIX[0]  its velocity at the start, in m/s
//   MODEL_MATRIX[1]  drag, fall in m/s², length in meters
//   MODEL_MATRIX[3]  where it starts
//   INSTANCE_CUSTOM  when, how long it lives, a number of its own, its kind
//   COLOR.r          the school whose colours it has
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://shaders/paint.gdshaderinc"

uniform float now = 0.0;
uniform vec3 inks[11];
uniform vec3 deeps[11];
uniform vec3 mids[11];
uniform vec3 cores[11];

varying vec2 spot;
varying flat float age;
varying flat float kind;
varying flat int school;

void vertex() {
	float seconds = now - INSTANCE_CUSTOM.x;
	age = seconds / max(INSTANCE_CUSTOM.y, 0.001);
	kind = INSTANCE_CUSTOM.w;
	school = int(COLOR.r + 0.5);
	spot = VERTEX.xy;
	vec3 start = MODEL_MATRIX[0].xyz;
	float drag = MODEL_MATRIX[1].x;
	float fall = MODEL_MATRIX[1].y;
	float slowed = (1.0 - exp(-drag * seconds)) / drag;
	vec3 place = MODEL_MATRIX[3].xyz + start * slowed - vec3(0.0, fall * 0.5 * seconds * seconds, 0.0);
	vec3 way = start * exp(-drag * seconds) - vec3(0.0, fall * seconds, 0.0);
	float pace = length(way) / max(length(start), 0.1);
	way = normalize(way + vec3(0.0, 0.0001, 0.0));
	vec3 eye = normalize(CAMERA_POSITION_WORLD - place);
	vec3 side = normalize(cross(way, eye) + vec3(0.00001));
	float half_length = MODEL_MATRIX[1].z * 0.5 * mix(0.45, 1.0, clamp(pace, 0.0, 1.0));
	float half_width = MODEL_MATRIX[1].z * mix(0.05, 0.085, INSTANCE_CUSTOM.z) * (1.0 - age * age);
	if (kind > 1.5) {
		// A glint is a small cross of light that turns.
		float turn = seconds * 3.0 + INSTANCE_CUSTOM.z * 6.0;
		way = normalize(INV_VIEW_MATRIX[0].xyz * sin(turn * 0.3) * 0.4 + INV_VIEW_MATRIX[1].xyz);
		side = normalize(cross(way, eye));
		half_width = half_length * 0.5;
	}
	place += way * spot.y * half_length + side * spot.x * half_width;
	if (age < 0.0 || age >= 1.0) {
		place = vec3(0.0, -1000.0, 0.0);
	}
	VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float room = pow(1.0 - abs(spot.y), 0.85);
	float heat = (1.0 - abs(spot.x) / max(room, 0.001)) * 1.5;
	if (kind > 1.5) {
		vec2 p = abs(spot) + 0.02;
		heat = (1.0 - pow(pow(p.x, 0.5) + pow(p.y, 0.5), 1.0)) * 4.0;
	}
	heat *= step(0.0, room);
	heat = min(heat, 2.0) - age * 0.35;
	vec4 done = paint(heat, inks[school], deeps[school], mids[school], cores[school] * 1.7);
	if (kind > 0.5 && kind < 1.5) {
		float cover = hard(0.15, heat) * 0.85;
		done = vec4(inks[school] * cover, cover);
	}
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
