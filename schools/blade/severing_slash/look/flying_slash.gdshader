// What one sees of a flying slash: a stroke with a white-hot edge, a silver back
// that is torn a little, and two hairlines behind it where it has just been. Used
// by flying_slash_look.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/blade/shared/steel.gdshaderinc"
#include "res://schools/blade/severing_slash/look/flying_slash_shape.gdshaderinc"

void vertex() {
	place = get_spot(UV);
	echo = UV2.x;
	vec3 corner = get_corner(MODELVIEW_MATRIX, place, echo);
	eye_distance = length(corner);
	POSITION = PROJECTION_MATRIX * vec4(corner, 1.0);
}

void fragment() {
	float s = place.x;
	float y = place.y;
	float thick = get_thickness(s);
	float is_echo = step(0.5, echo);
	float seed = slash_now.z;
	float torn = paint_noise(vec2(s * 4.0 + seed, 1.0)) * 0.6 + paint_noise(vec2(s * 13.0 + seed, 4.0)) * 0.4;
	float above = 0.04 * thick * mix(1.0, 0.15, is_echo);
	float below = mix(0.07 * thick * (0.7 + 0.5 * torn), 0.006 * thick, is_echo);
	float edge = min(above - y, y + below) * slash_now.y;
	// Both ends run out to nothing, and their outline with them.
	edge -= 0.034 * (1.0 - smoothstep(0.0, 0.22, thick));

	float white = max(hard(0.0, y + 0.018 * thick), is_echo);
	float grain = step(y, -0.045 * thick) * 0.7;
	vec4 done = steel(edge, white, grain, 0.42 * (1.0 - is_echo) * smoothstep(0.0, 0.6, thick));
	float fade = mix(1.0, 0.6 / max(echo, 1.0), is_echo);
	// One that flies past the camera must not hide the fight.
	fade *= smoothstep(3.0, 7.0, eye_distance);
	// The strip ends, and the light with it.
	float rim = smoothstep(REACH, REACH * 0.55, abs(y));
	ALBEDO = done.rgb * mix(rim, 1.0, done.a) * fade;
	ALPHA = done.a * fade;
	PREMUL_ALPHA_FACTOR = 1.0;
}
