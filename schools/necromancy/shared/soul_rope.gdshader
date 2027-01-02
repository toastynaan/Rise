// A tail of soul fire through a row of points, always turned to the camera: a black
// strip with a torn green border and a hot line that jumps from side to side. Built
// by BloodStrand, see schools/water/shared/rope.gdshader for what each vertex carries.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/necromancy/shared/soul_fire.gdshaderinc"

// How fast the fire runs along it, in meters a second.
uniform float pace = 3.0;
// Above 0 it tears. At 1 it is gone.
instance uniform float torn = 0.0;

const float ROOM = 2.4;

void vertex() {
	vec3 to_camera = normalize(CAMERA_POSITION_WORLD - VERTEX);
	vec3 side = cross(normalize(NORMAL), to_camera);
	side = length(side) > 0.001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(VERTEX + side * UV.y * max(UV2.x, 0.001) * ROOM, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	float along = UV.x - TIME * pace;
	float across = UV.y * ROOM;
	float way = step(0.0, across);
	// Teeth along both borders that lean backward.
	float tooth = fract(along * 1.9 + way * 0.45) * (0.55 + 0.9 * paint_hash(vec2(floor(along * 1.9 + way * 0.45), way)));
	across += (soul_zigzag(along * 1.3) - 0.5) * 0.55;
	float heat = 0.62 + tooth * 0.95 - abs(across);
	heat = min(heat, 1.0 - torn * 1.7 + (soul_zigzag(along * 3.1 + across) - 0.5) * 1.4 * torn);
	float inside = hard(0.0, heat);
	vec3 tone = mix(SOUL_BLACK, SOUL_GREEN, hard(0.14, heat));
	tone = mix(tone, SOUL_BLACK, hard(0.52, heat));
	float line = 0.2 - abs(across - (soul_zigzag(along * 2.3 + 0.3) - 0.5) * 0.6);
	tone = mix(tone, SOUL_HOT * 1.15, hard(0.06, line));
	ALBEDO = tone * inside * soul_light();
	ALPHA = inside;
	PREMUL_ALPHA_FACTOR = 1.0;
}
