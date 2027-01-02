// A rope of running blood through a row of points, always turned to the camera.
// Drips hang from its lower side and beads run along it. Built by blood_strand.gd:
// VERTEX is a point, NORMAL the way there, UV.x meters along it, UV.y the side from
// -1 to 1, UV2.x half its width there.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/blood/shared/blood.gdshaderinc"

// Above 0 it is this many thin strings that wind around each other.
uniform float braid = 0.0;
// How tightly they wind, in turns for each meter.
uniform float twist = 1.4;
// How fast the blood runs along it, in meters a second.
uniform float pace = 3.0;
uniform float drips : hint_range(0.0, 2.0) = 1.0;
uniform float glow = 0.5;
// Above 0 it tears into drops. At 1 it is gone.
instance uniform float torn = 0.0;

const float ROOM = 2.3;

varying float below;
varying float wide;

void vertex() {
	vec3 to_camera = normalize(CAMERA_POSITION_WORLD - VERTEX);
	vec3 side = cross(normalize(NORMAL), to_camera);
	side = length(side) > 0.001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	// Above 0 on the side that hangs down.
	below = -side.y * UV.y;
	wide = UV2.x;
	VERTEX = (VIEW_MATRIX * vec4(VERTEX + side * UV.y * max(UV2.x, 0.001) * ROOM, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

float string_edge(float along, float across, float number) {
	// Two strings cross like the links of a chain, three wind like a rope.
	float turn = along * twist * TAU + number * (braid > 2.5 ? 2.09 : PI) - TIME * 2.0;
	float middle = sin(turn) * 0.62 * (0.7 + 0.5 * paint_noise(vec2(along * 2.0, number)));
	float thick = 0.24 + 0.2 * paint_noise(vec2(along * 5.0 - TIME * pace, number * 7.0));
	return thick - abs(across - middle);
}

void fragment() {
	float along = UV.x;
	float across = UV.y * ROOM;
	float moving = along - TIME * pace;
	float edge;
	if (braid > 0.0) {
		edge = max(string_edge(along, across, 0.0), string_edge(along, across, 1.0));
		edge = max(edge, string_edge(along, across, 2.0) - (braid > 2.5 ? 0.0 : 10.0));
		edge *= wide;
	} else {
		float bulge = paint_noise(vec2(moving * 2.6, 1.0));
		float room = 0.72 + 0.5 * bulge;
		// Drips: narrow, far apart, each at another length.
		float drop_at = paint_noise(vec2(along * 7.0 - TIME * pace * 0.25, 5.0));
		room += drips * smoothstep(0.64, 0.9, drop_at) * 1.15 * clamp(below * 1.4, 0.0, 1.0);
		edge = (room - abs(across)) * wide;
	}
	edge = min(edge, (paint_noise(vec2(along * 5.0, 9.0)) * 0.7 + paint_noise(vec2(along * 2.0, across * 0.7)) * 0.3 + 0.1 - torn * 1.15) * 0.6);
	float white = hard(0.0, 0.16 - abs(across + 0.34 + 0.2 * paint_noise(vec2(moving * 2.0, 4.0)))) * step(0.66, paint_noise(vec2(moving * 2.2, 8.0))) * step(braid, 0.0);
	vec4 done = blood_flat(edge, vec2(moving, across * wide), braid > 0.0 ? wide * 0.09 : max(wide * 0.3, 0.012), white, glow * (1.0 - torn));
	float rim = smoothstep(1.0, 0.8, abs(UV.y));
	ALBEDO = done.rgb * mix(rim, 1.0, done.a);
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
