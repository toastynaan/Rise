// Blood that explodes out of a body: the shared splash on a card that turns to the camera.
// Used by blood_blast.gd. Made for a QuadMesh.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/blood/shared/blood.gdshaderinc"
#include "res://shaders/psx/sprites.gdshaderinc"

// Half its width in meters, how far it has come from 0 to 1, and a number of its own.
instance uniform float reach = 1.5;
instance uniform float age = 0.0;
instance uniform float seed = 0.0;

void vertex() {
	vec3 middle = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	middle *= 1.0 - min(0.6 / max(length(middle), 1.0), 0.4);
	MODELVIEW_MATRIX = mat4(1.0);
	VERTEX = middle + vec3((UV - vec2(0.5, 0.58)) * vec2(2.0, -2.0) * reach, 0.0);
}

void fragment() {
	vec4 seen = sprite(SPLASH, sprite_mirror(UV, seed), 0.1 + age * 0.9);
	vec3 tone = mix(BLOOD_DARK * 0.5, BLOOD_RED * 0.8, smoothstep(0.15, 0.9, seen.r));
	tone += BLOOD_HOT * seen.g * 0.5;
	float cover = step(0.35, seen.a) * (1.0 - smoothstep(0.8, 1.0, age)) * smoothstep(1.5, 4.0, length(VERTEX));
	ALBEDO = tone * cover;
	ALPHA = cover;
	PREMUL_ALPHA_FACTOR = 1.0;
}
