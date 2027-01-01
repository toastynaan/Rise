// What a sword that is shot or falls leaves in the air: a long, pointed tail of
// light with thin lines beside it. It always turns its broad side to the camera.
// The node points along -Z, and the tail lies behind it. Used by sword_streak.gd,
// on the band of arc_mesh.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://schools/blade/shared/steel.gdshaderinc"

// Its length and half its width in meters, how far it has gone from 0 to 1, and a
// number of its own.
instance uniform vec4 tail_now = vec4(4.0, 0.2, 0.0, 0.0);

void vertex() {
	vec3 back = normalize(MODEL_MATRIX[2].xyz);
	vec3 place = MODEL_MATRIX[3].xyz + back * UV.x * tail_now.x;
	vec3 side = normalize(cross(back, CAMERA_POSITION_WORLD - place) + vec3(0.00001));
	place += side * (UV.y * 2.0 - 1.0) * tail_now.y * 1.7;
	VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float x = UV.x;
	float y = (UV.y * 2.0 - 1.0) * 1.7;
	float gone = tail_now.z;
	float bristle = paint_noise(vec2(y * 7.0 + tail_now.w * 19.0, x * 5.0 - TIME * 16.0));
	float room = pow(1.0 - x, 1.4) * (1.0 - gone) * (0.6 + 0.45 * bristle);
	float body = (room - abs(y)) * tail_now.y;
	float aside = 1.05 + 0.2 * tail_now.w;
	float line = (0.075 * (1.0 - x) * (1.0 - gone) * step(0.1, x) - abs(abs(y) - aside * (1.0 - x * 0.6))) * tail_now.y;
	float edge = max(body, line);
	edge = min(edge, (1.0 - x - 0.25 * bristle) * 0.5);
	float white = max(hard(0.0, body - room * 0.35 * tail_now.y), step(0.0, line));
	vec4 done = steel(edge, white, step(0.4, x) * step(0.5, bristle), 0.5 * (1.0 - x) * (1.0 - gone));
	ALBEDO = done.rgb * mix(smoothstep(1.7, 1.3, abs(y)), 1.0, done.a);
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
