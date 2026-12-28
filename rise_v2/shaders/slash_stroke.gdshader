// A straight cut, painted with one fast stroke: it shoots along its line, then
// thins out from behind. Drawn on a ribbon that turns to the camera.
// Used by SlashStrokes.
// VERTEX           x = along the cut (-1 to 1), y = across it (-1 to 1)
// COLOR            r = the school whose paint it has
// INSTANCE_CUSTOM  x = when it started, y = how long it lasts, z = seed,
//                  w = half its width in meters
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://shaders/paint.gdshaderinc"

uniform float now = 0.0;
uniform vec3 inks[11];
uniform vec3 deeps[11];
uniform vec3 mids[11];
uniform vec3 cores[11];

varying vec2 spot;
varying flat float age;
varying flat float seed;
varying flat int school;

void vertex() {
	age = (now - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.y, 0.001);
	seed = INSTANCE_CUSTOM.z;
	school = int(COLOR.r + 0.5);
	spot = VERTEX.xy;
	vec3 way = MODEL_MATRIX[0].xyz;
	vec3 place = MODEL_MATRIX[3].xyz + way * VERTEX.x;
	vec3 eye = CAMERA_POSITION_WORLD - place;
	float away = length(eye);
	float width = clamp(INSTANCE_CUSTOM.w, away * 0.006, away * 0.05);
	place += normalize(cross(way, eye) + vec3(0.00001)) * VERTEX.y * width;
	place += eye / max(away, 0.1) * 0.35;
	if (age < 0.0 || age >= 1.0) {
		place = vec3(0.0, -1000.0, 0.0);
	}
	VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float head = mix(-0.6, 1.05, clamp(age / 0.22, 0.0, 1.0));
	float tail = mix(-1.05, 1.0, smoothstep(0.35, 1.0, age));
	float x = spot.x;
	float bristle = paint_noise(vec2(x * 5.0 + seed * 9.0, spot.y * 7.0 + seed));
	float room = max(1.0 - x * x, 0.0) * mix(1.0, 0.35, age) * smoothstep(0.0, 0.5, x - tail + 0.12 * bristle);
	float side = spot.y > 0.0 ? 1.0 : 0.62 + 0.38 * bristle;
	float heat = (1.0 - abs(spot.y) / max(room * side, 0.0005)) * 1.35;
	heat *= step(x, head) * step(tail, x);
	vec4 done = paint(heat, inks[school], deeps[school], mids[school], cores[school] * 1.3);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
