// The stroke behind something that flies: as wide as the shot at its head, then
// drawn out to a point, with loose bristles. The strip turns to the camera.
// Used by ShotTrail. UV.y is 0 at the head and 1 at the end.
// INSTANCE_CUSTOM  x = seed, y = strength (0 to 1). See is_single
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 ink : source_color = vec3(0.1, 0.14, 0.27);
uniform vec3 deep : source_color = vec3(0.35, 0.47, 0.75);
uniform vec3 mid : source_color = vec3(0.77, 0.85, 1.0);
uniform vec3 core : source_color = vec3(1.0);
// Without a batch there are no numbers of its own to read.
uniform bool is_single = false;

varying flat vec2 custom;
varying float meters;

void vertex() {
	custom = is_single ? vec2(0.37, 1.0) : INSTANCE_CUSTOM.xy;
	vec3 along = MODEL_MATRIX[2].xyz;
	vec3 place = MODEL_MATRIX[3].xyz + along * UV.y;
	vec3 side = normalize(cross(along, place - CAMERA_POSITION_WORLD) + vec3(0.00001));
	meters = UV.y * length(along);
	place += side * (UV.x * 2.0 - 1.0) * length(MODEL_MATRIX[0].xyz);
	VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float across = abs(UV.x * 2.0 - 1.0);
	float bristle = paint_noise(vec2(UV.x * 9.0 + custom.x * 40.0, meters * 1.5 - TIME * 14.0)) * 0.6 + paint_noise(vec2(UV.x * 24.0, meters * 3.0 - TIME * 22.0)) * 0.4;
	float room = pow(1.0 - UV.y, 0.8) * (0.55 + 0.6 * bristle) * smoothstep(0.0, 0.06, UV.y + 0.02);
	float heat = (1.0 - across / max(room, 0.001)) * (1.3 - UV.y * 0.55) - UV.y * bristle * 0.5;
	heat -= (1.0 - custom.y) * 0.8 + (1.0 - smoothstep(1.0, 3.0, -VERTEX.z)) * 0.6;
	vec4 done = paint(heat, ink, deep, mid, core * 1.2);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
