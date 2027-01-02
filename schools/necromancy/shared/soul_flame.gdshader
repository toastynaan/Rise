// One burst of soul fire on a card that turns to the camera and stands on its foot.
// soul_flames.gd packs the numbers of each into its instance transform:
//   MODEL_MATRIX[0]  how far its top hangs over, in heights
//   MODEL_MATRIX[1]  width, height, how black it is (0 to 1)
//   MODEL_MATRIX[2]  how fast its foot moves, in m/s
//   MODEL_MATRIX[3]  where its foot is
//   INSTANCE_CUSTOM  when, a number of its own, how long it lives in seconds
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/necromancy/shared/soul_fire.gdshaderinc"

// Set by soul_flames.gd.
uniform float now = 0.0;

varying vec2 spot;
varying flat float number;
varying flat float age;
varying flat float share;
varying flat float black;

void vertex() {
	mat4 piece = MODEL_MATRIX;
	age = now - INSTANCE_CUSTOM.x;
	number = INSTANCE_CUSTOM.y;
	share = clamp(age / INSTANCE_CUSTOM.z, 0.0, 1.0);
	black = piece[1].z;
	float alive = step(0.0, age) * step(share, 0.999);
	float up = 1.0 - pow(1.0 - clamp(age / (INSTANCE_CUSTOM.z * 0.28), 0.0, 1.0), 2.0);
	spot = vec2(VERTEX.x * 2.0, VERTEX.y);
	vec3 foot = piece[3].xyz + piece[2].xyz * max(age, 0.0);
	vec3 to_camera = CAMERA_POSITION_WORLD - foot;
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), vec3(to_camera.x, 0.001, to_camera.z)));
	float tall = piece[1].y * mix(0.25, 1.0, up) * (1.0 + 0.2 * share);
	vec3 place = foot + right * VERTEX.x * piece[1].x * mix(0.7, 1.0, up);
	place += (vec3(0.0, 1.0, 0.0) + piece[0].xyz * VERTEX.y) * VERTEX.y * tall;
	// Flames in the camera's face would cover the fight.
	alive *= step(1.6, length(to_camera));
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = mix(foot, place, alive);
}

void fragment() {
	float heat = soul_tongues(spot.x, spot.y, number, age);
	// It comes apart into holes that open from its heart.
	float gone = smoothstep(0.45, 1.0, share);
	heat -= gone * (0.25 + 0.9 * soul_zigzag(spot.y * 4.0 + spot.x * 2.0 + number * 9.0));
	vec4 fire = soul_paint(heat, gone);
	fire.rgb = mix(fire.rgb, SOUL_BLACK * fire.a + SOUL_GREEN * fire.a * (1.0 - hard(0.13, heat)) * 0.8, black);
	ALBEDO = fire.rgb * soul_light();
	ALPHA = fire.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
