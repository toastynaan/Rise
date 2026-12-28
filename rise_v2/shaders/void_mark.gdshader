shader_type spatial;
// The slit an enemy vanishes into or steps out of: a thin upright line of
// light that always faces the camera. INSTANCE_CUSTOM.x is its age, 0 to 1.
// Used by VoidFx.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.72, 0.32, 1.0);
varying flat float age;

void vertex() {
	age = INSTANCE_CUSTOM.x;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz));
	mat4 turned = MODEL_MATRIX;
	turned[0].xyz = side * length(MODEL_MATRIX[0].xyz);
	turned[2].xyz = cross(side, vec3(0.0, 1.0, 0.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * turned;
}

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	float width = mix(0.75, 0.05, sqrt(age)) * (1.0 - place.y * place.y) + 0.0005;
	float heat = (1.0 - abs(place.x) / width) * mix(1.25, 0.7, age);
	// Black at its lips, so it reads as a slit and not as a lamp.
	vec4 done = paint(heat, vec3(0.012, 0.0, 0.025), tint * 0.3, tint, vec3(1.0, 0.86, 1.0) * 1.25);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
