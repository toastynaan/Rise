// A rope of running water through a row of points, always turned to the camera. Foam
// lines its borders, and pointed flicks tear off backward. Built by BloodStrand, which
// any school can use for a rope: VERTEX is a point, NORMAL the way there, UV.x meters
// along it, UV.y the side from -1 to 1, UV2.x half its width there.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/water/shared/water.gdshaderinc"

uniform float dark : hint_range(0.0, 1.0) = 0.0;
// How fast the water runs along it, in meters a second.
uniform float pace = 5.0;
// Above 0 it tears. At 1 it is gone.
instance uniform float torn = 0.0;

const float ROOM = 2.2;

varying float wide;

void vertex() {
	vec3 to_camera = normalize(CAMERA_POSITION_WORLD - VERTEX);
	vec3 side = cross(normalize(NORMAL), to_camera);
	side = length(side) > 0.001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	wide = UV2.x;
	VERTEX = (VIEW_MATRIX * vec4(VERTEX + side * UV.y * max(UV2.x, 0.001) * ROOM, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	float moving = UV.x - TIME * pace;
	float across = UV.y * ROOM;
	float shapes = paint_noise(vec2(moving * 1.7, across * 1.6 + 3.0));
	float flick = water_flick(-moving * 1.6 + step(0.0, across) * 0.5, 2.0 + step(0.0, across));
	float edge = 0.72 + 0.95 * flick - abs(across);
	// Slits along the stream.
	edge = min(edge, (0.86 - paint_noise(vec2(moving * 1.1, across * 2.6 + 8.0))) * 2.2);
	edge = min(edge, 1.0 - torn * 1.9 + (shapes - 0.5) * 1.5 * torn);
	float inside = hard(0.0, edge);
	vec3 tone = mix(water_cyan(dark), water_blue(dark), hard(0.45, shapes));
	tone = mix(tone, water_deep(dark), hard(0.0, 0.34 - abs(across - 0.2 + (shapes - 0.5) * 0.7)));
	tone = mix(water_pale(dark), tone, hard(0.34, edge));
	tone = mix(water_foam(dark) * WATER_SHINE, tone, hard(0.2, edge));
	ALBEDO = tone * inside;
	ALPHA = inside;
	PREMUL_ALPHA_FACTOR = 1.0;
}
