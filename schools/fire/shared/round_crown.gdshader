// The flames of a round fire. They stand upright on any slope and run slowly
// around its edge. Made for FlameMeshes.ring(1, n). Used by round_fires.gd.
//   INSTANCE_CUSTOM  a number of its own, 0..1 as it lights up, 0..1 as it dies,
//                    above 0 for a moment when it flares up
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/fire/shared/flame.gdshaderinc"

// Half a flame's width, and its height, on a circle of 1 m.
uniform float flame_width : hint_range(0.05, 2.0) = 0.32;
uniform float flame_height : hint_range(0.1, 3.0) = 0.55;
uniform float turns : hint_range(-4.0, 4.0) = 0.9;
uniform float now = 0.0;
// How many flames stand around it. Set by round_fires.gd.
uniform float in_a_row = 7.0;

varying flat vec2 self;
varying flat vec2 size;

void vertex() {
	float lit = INSTANCE_CUSTOM.y;
	float flare = INSTANCE_CUSTOM.w;
	float wide = length(MODEL_MATRIX[0].xyz);
	float turn = now * turns + INSTANCE_CUSTOM.x * TAU;
	vec2 to_camera = (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz).xz;
	float slot = flame_slot(UV2.x, in_a_row, atan(-to_camera.y, -to_camera.x) - turn);
	float angle = slot / in_a_row * TAU + turn;
	vec3 luck = flame_luck(slot, 1.0);
	angle += (luck.x - 0.5) * 0.5 * TAU / in_a_row;
	vec3 out_way = vec3(cos(angle), 0.0, sin(angle));
	vec3 foot = (MODEL_MATRIX * vec4(out_way * mix(0.66, 0.9, luck.y) * lit, 1.0)).xyz;
	// A wider circle has wider flames, but not as much taller ones.
	size = vec2(flame_width * wide, flame_height * sqrt(wide) * mix(0.65, 1.35, luck.z) * (1.0 + flare * 1.4)) * lit;
	vec3 lean = vec3(out_way.z, 0.0, -out_way.x) * 0.2 * sign(turns);
	self = vec2(fract(luck.x + INSTANCE_CUSTOM.x), max(INSTANCE_CUSTOM.z, flame_closeness(length(CAMERA_POSITION_WORLD - foot))));
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = flame_corner(UV, foot, size.x, size.y, lean, CAMERA_POSITION_WORLD, INV_VIEW_MATRIX[1].xyz);
}

void fragment() {
	vec4 fire = flame(UV, size, self.x, now, self.y);
	ALBEDO = fire.rgb;
	ALPHA = fire.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
