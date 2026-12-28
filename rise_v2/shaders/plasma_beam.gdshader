// A beam of plasma along the instance's Y axis: a white core in a shell of
// orange and violet that runs along it. The strip turns to the camera and
// clears away in front of it. Used by PlasmaBeamsView.
// VERTEX           x = side of the strip (-1 or 1), y = how far along (0 to 1)
// INSTANCE_CUSTOM  x = seed, y = strength, z = width in meters,
//                  w = 1 or -1 when it is dimmer at its far or near end,
//                  where many beams meet
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 hot : source_color = vec3(1.0, 0.5, 0.16);
uniform vec3 deep : source_color = vec3(0.36, 0.16, 0.92);

varying float across;
varying float along;
varying float light;
varying flat float seed;

float hash(float n) {
	return fract(sin(n * 127.13) * 43758.5453);
}

float ripple(float x) {
	float cell = floor(x);
	float f = fract(x);
	return mix(hash(cell), hash(cell + 1.0), f * f * (3.0 - 2.0 * f));
}

vec3 path(float t, mat4 at, float size, float own) {
	float ends = min(1.0, min(t, 1.0 - t) * 6.0);
	float sway = (ripple(t * size * 0.9 + own + TIME * 5.0) - 0.5) + 0.5 * (ripple(t * size * 2.3 - own - TIME * 9.0) - 0.5);
	float lift = ripple(t * size * 0.7 + own * 3.0 - TIME * 4.0) - 0.5;
	return at[3].xyz + at[1].xyz * t + (at[0].xyz * sway + at[2].xyz * lift) * 0.22 * ends;
}

void vertex() {
	seed = INSTANCE_CUSTOM.x;
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 place = path(VERTEX.y, MODEL_MATRIX, size, seed);
	vec3 next = path(VERTEX.y + 0.02, MODEL_MATRIX, size, seed);
	vec3 eye = CAMERA_POSITION_WORLD - place;
	float away = length(eye);
	float width = clamp(INSTANCE_CUSTOM.z * 0.5, away * 0.004, away * 0.03);
	place += normalize(cross(next - place, eye) + vec3(0.00001)) * VERTEX.x * width;
	light = INSTANCE_CUSTOM.y * smoothstep(1.2, 3.5, away);
	float meets = INSTANCE_CUSTOM.w > 0.5 ? 1.0 - VERTEX.y : VERTEX.y;
	light *= abs(INSTANCE_CUSTOM.w) > 0.5 ? mix(0.22, 1.0, smoothstep(0.0, 3.0, meets * size)) : 1.0;
	across = VERTEX.x;
	along = VERTEX.y * size;
	VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float a = abs(across);
	float run = ripple(along * 1.6 - TIME * 14.0 + seed) * 0.6 + ripple(along * 4.1 + TIME * 9.0 - seed) * 0.4;
	float heat = 1.3 - a * (1.55 - 0.65 * run);
	heat -= (1.0 - clamp(light, 0.0, 1.0)) * 0.95;
	vec4 done = paint(heat, deep * 0.14, deep, hot, vec3(1.0, 0.95, 0.86) * 1.4);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
