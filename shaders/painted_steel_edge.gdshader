// The ink outline of a blade: the inside of a slightly larger one. It is as
// wide on the screen near by as far away. Used by SwordMesh.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(0.08, 0.11, 0.25);

void vertex() {
	float size = max(length(MODEL_MATRIX[0].xyz), 0.001);
	float away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float width = clamp(away * 0.0022, 0.008, 0.05) / size;
	VERTEX.xy += sign(VERTEX.xy) * width;
	VERTEX.z += sign(VERTEX.z) * width * 1.6;
}

void fragment() {
	ALBEDO = color;
}
