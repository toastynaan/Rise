// A circle of fire around the player, and the arms of Fire Spin. Made for the
// meshes of FlameMeshes.ring() and FlameMeshes.arms().
// Every value is set by flame_circle.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/fire/shared/flame.gdshaderinc"

// Half the width of a flame, in meters.
uniform float flame_width : hint_range(0.1, 2.0) = 0.78;
// How far a flame leans back as it runs, for each meter of its height.
uniform float lean : hint_range(0.0, 2.0) = 0.2;
// How much lower it burns on the side of the camera, so the player stays seen.
uniform float lower_near_camera : hint_range(0.0, 1.0) = 0.6;
uniform float now = 0.0;
uniform float radius = 3.2;
uniform float half_width = 0.5;
// Above 0 for the arms: how far out they reach.
uniform float arm_reach = 0.0;
uniform float arm_bend = 0.5;
uniform float tall = 1.5;
uniform float turn = 0.0;
// How many flames stand in each row.
uniform float in_a_row = 48.0;
uniform float way = 1.0;
uniform float lit = 1.0;
uniform float burnt = 0.0;
// Heights of the ground around the ring, seen from its middle.
uniform float ground[16];

varying flat vec2 self;
varying flat vec2 size;

void vertex() {
	bool is_arm = arm_reach > 0.0;
	vec3 to_camera = normalize((CAMERA_POSITION_WORLD - NODE_POSITION_WORLD) * vec3(1.0, 0.0, 1.0) + vec3(0.0001));
	float angle;
	float across;
	vec3 luck;
	float up = 1.0;
	if (is_arm) {
		// An arm hangs back the further out it is, like a whip.
		float points_near = dot(vec2(cos(UV2.x + turn), sin(UV2.x + turn)), to_camera.xz);
		across = points_near > 0.0 ? UV2.y : 1.0 - UV2.y;
		luck = flame_luck(across * 40.0, UV2.x);
		angle = UV2.x + turn - way * across * arm_bend;
	} else {
		float slot = flame_slot(UV2.x, in_a_row, atan(-to_camera.z, -to_camera.x) - turn);
		angle = slot / in_a_row * TAU + turn;
		// The inner row is the far one on the near side.
		across = UV2.y * (dot(vec2(cos(angle), sin(angle)), to_camera.xz) > 0.0 ? 1.0 : -1.0);
		luck = flame_luck(slot, across);
		angle += (across * 0.25 + (luck.x - 0.5) * 0.6) * TAU / in_a_row;
		// It lights up running around, not everywhere at once.
		up = clamp(lit * 2.0 - slot / in_a_row, 0.0, 1.0);
	}
	vec3 out_way = vec3(cos(angle), 0.0, sin(angle));
	vec3 onward = vec3(-out_way.z, 0.0, out_way.x) * way;
	float out_by = is_arm ? mix(radius, arm_reach, across) : radius + (across + (luck.y - 0.5) * 0.5) * half_width;

	float at = fract(angle / TAU) * 16.0;
	int first = int(at) % 16;
	float floor_height = mix(ground[first], ground[(first + 1) % 16], fract(at));

	float near = max(dot(out_way, to_camera), 0.0);
	float high = tall * mix(0.65, 1.35, luck.z) * (1.0 - lower_near_camera * near);
	float wide = flame_width;
	if (is_arm) {
		up = clamp(lit * 2.0, 0.0, 1.0);
		high *= mix(1.25, 0.75, across);
		wide *= mix(1.5, 0.9, across);
	}
	size = vec2(wide, high) * mix(0.3, 1.0, up) * step(0.01, up);
	vec3 foot = NODE_POSITION_WORLD + out_way * out_by + vec3(0.0, floor_height, 0.0);
	self = vec2(luck.x, max(burnt, flame_closeness(length(CAMERA_POSITION_WORLD - foot))));
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = flame_corner(UV, foot, size.x, size.y, out_way * 0.12 - onward * lean, CAMERA_POSITION_WORLD, INV_VIEW_MATRIX[1].xyz);
}

void fragment() {
	vec4 fire = flame(UV, size, self.x, now, self.y);
	ALBEDO = fire.rgb;
	ALPHA = fire.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
