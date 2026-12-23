shader_type spatial;
// The slit an enemy vanishes into or steps out of: a thin upright line of
// light that always faces the camera. INSTANCE_CUSTOM.x is its age, 0 to 1.
// Used by VoidFx.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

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
	float width = mix(0.7, 0.03, sqrt(age)) * (1.0 - place.y * place.y);
	float body = smoothstep(width, width * 0.2, abs(place.x));
	float core = smoothstep(width * 0.35, 0.0, abs(place.x));
	ALBEDO = mix(tint, vec3(1.0, 0.88, 1.0), core * 0.7);
	ALPHA = body * (1.0 - age) * 0.6;
}
