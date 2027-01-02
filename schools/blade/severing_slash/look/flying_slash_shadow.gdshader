// The shadow of a flying slash on the ground. It tells how high the slash flies and
// where it is going. Used by flying_slash_look.gd.
shader_type spatial;
render_mode cull_disabled;

#include "res://schools/blade/severing_slash/look/flying_slash_shape.gdshaderinc"

void vertex() {
	place = get_spot(UV);
	echo = UV2.x;
	vec3 corner = get_corner(MODELVIEW_MATRIX, place, echo);
	eye_distance = length(corner);
	POSITION = PROJECTION_MATRIX * vec4(corner, 1.0);
}

void fragment() {
	if (echo > 0.5 || abs(place.y) > 0.085 * get_thickness(place.x)) {
		discard;
	}
}
