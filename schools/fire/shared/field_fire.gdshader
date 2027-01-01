// The low flames on a patch of burning ground. They stand upright on any slope,
// with gaps between them, a little taller in the middle. Made for
// FlameMeshes.field(). Used by fire_patches_view.gd.
//   INSTANCE_CUSTOM  a number of its own, 0..1 as it lights up, 0..1 as it dies,
//                    how tall it burns (1 is normal)
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/fire/shared/flame.gdshaderinc"

// Half a flame's width, and its height, in meters.
uniform float flame_width : hint_range(0.05, 2.0) = 0.42;
uniform float flame_height : hint_range(0.1, 3.0) = 0.85;
uniform float now = 0.0;

varying flat vec2 self;
varying flat vec2 size;

void vertex() {
	float lit = INSTANCE_CUSTOM.y;
	float out_by = length(UV2);
	vec3 luck = flame_luck(UV2.x * 41.0 + INSTANCE_CUSTOM.x * 17.0, UV2.y * 29.0);
	vec3 foot = (MODEL_MATRIX * vec4(UV2.x * 0.86 * lit, 0.0, UV2.y * 0.86 * lit, 1.0)).xyz;
	// Each flame comes and goes, so the patch never stands still.
	float breath = 0.75 + 0.35 * sin(now * (1.5 + luck.y * 2.0) + luck.x * 20.0);
	size = vec2(flame_width, flame_height * mix(0.7, 1.3, luck.z) * mix(1.15, 0.7, out_by) * breath) * lit;
	size.y *= INSTANCE_CUSTOM.w;
	self = vec2(luck.x, max(INSTANCE_CUSTOM.z, flame_closeness(length(CAMERA_POSITION_WORLD - foot))));
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = flame_corner(UV, foot, size.x, size.y, vec3(luck.y - 0.5, 0.0, luck.x - 0.5) * 0.3, CAMERA_POSITION_WORLD, INV_VIEW_MATRIX[1].xyz);
}

void fragment() {
	vec4 fire = flame(UV, size, self.x, now, self.y);
	ALBEDO = fire.rgb;
	ALPHA = fire.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
