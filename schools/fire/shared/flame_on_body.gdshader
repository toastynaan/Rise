// The flame of a burning body or a flying ember. Made for FlameCards, which
// tells how its numbers are packed.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/fire/shared/flame.gdshaderinc"

varying flat vec2 size;
varying flat vec3 self;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	size = vec2(length(MODEL_MATRIX[0].xyz) * 0.5, length(MODEL_MATRIX[1].xyz));
	self = vec3(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.x * 9.0 + TIME, 1.0 - clamp(INSTANCE_CUSTOM.y, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = flame_corner(UV, foot, size.x, size.y, INV_VIEW_MATRIX[0].xyz * INSTANCE_CUSTOM.z, CAMERA_POSITION_WORLD, INV_VIEW_MATRIX[1].xyz);
}

void fragment() {
	vec4 fire = flame(UV, size, self.x, self.y, self.z);
	ALBEDO = fire.rgb;
	ALPHA = fire.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
