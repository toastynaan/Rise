// Flames that stay where they erupted: they leap up, flicker, and come off the
// ground in rags as they die.
// flame_batch.gd packs the numbers of each into its instance transform:
//   MODEL_MATRIX[0]  half its width, its height
//   MODEL_MATRIX[1]  how far it leans, x and z
//   MODEL_MATRIX[3]  where its foot is
//   INSTANCE_CUSTOM  when, a number of its own, how long it lives in seconds,
//                    how fast the fire streams up in it (1 is normal)
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/fire/shared/flame.gdshaderinc"

// Set by flame_batch.gd.
uniform float now = 0.0;
// Below 1 while very many burn, so that they do not fill the screen.
uniform float crowding = 1.0;
// Seconds until it has its whole height.
uniform float leaps_up : hint_range(0.01, 1.0) = 0.13;
// The share of its life after which it begins to die.
uniform float dies_from : hint_range(0.0, 1.0) = 0.3;
// How fast a dying flame rises, in m/s, and how fast it drifts as it leans.
uniform float floats_up : hint_range(0.0, 5.0) = 1.3;
uniform float drifts : hint_range(0.0, 5.0) = 1.6;

varying flat vec4 self;
varying flat vec2 size;

void vertex() {
	mat4 piece = MODEL_MATRIX;
	float age = now - INSTANCE_CUSTOM.x;
	float life = clamp(age / INSTANCE_CUSTOM.z, 0.0, 1.0);
	float alive = step(0.0, age) * step(life, 0.999);
	float up = 1.0 - pow(1.0 - clamp(age / leaps_up, 0.0, 1.0), 2.0);
	float burnt = smoothstep(dies_from, 1.0, life);
	vec3 lean = vec3(piece[1].x, 0.0, piece[1].y);
	size = vec2(piece[0].x * mix(0.55, 1.0, up), piece[0].y * mix(0.3, 1.0, up) * crowding) * alive;
	vec3 foot = piece[3].xyz + (vec3(0.0, floats_up * burnt, 0.0) + lean * drifts) * max(age, 0.0) * 0.5;
	float near = flame_closeness(length(CAMERA_POSITION_WORLD - foot));
	self = vec4(INSTANCE_CUSTOM.y, age * INSTANCE_CUSTOM.w, max(burnt, near), 0.0);
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = flame_corner(UV, foot, size.x, size.y, lean, CAMERA_POSITION_WORLD, INV_VIEW_MATRIX[1].xyz);
}

void fragment() {
	vec4 fire = flame(UV, size, self.x, self.y, self.z);
	ALBEDO = fire.rgb;
	ALPHA = fire.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
