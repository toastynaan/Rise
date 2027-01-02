// A small diamond of light that rises beside the beam behind the main menu.
// Used by Vista.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(0.86, 0.56, 1.0);

varying float shine;

void vertex() {
	// Always turned to the camera. It comes and goes over its life.
	mat4 turned_to_camera = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * turned_to_camera * mat4(length(MODEL_MATRIX[0].xyz));
	MODELVIEW_MATRIX[3] = VIEW_MATRIX * MODEL_MATRIX[3];
	shine = sin(INSTANCE_CUSTOM.y * 3.14159);
}

void fragment() {
	vec2 off = abs(UV - 0.5) * 2.0;
	ALBEDO = color * step(off.x + off.y, 1.0) * shine * 1.3;
}
