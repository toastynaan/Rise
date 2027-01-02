// A splinter of hard blood that tumbles as it flies. Made for the splinter of
// blood_crystal.gd. Used in blood_shed.tscn.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://schools/blood/shared/blood.gdshaderinc"
#include "res://schools/shared/shed_place.gdshaderinc"

varying float own;
varying vec3 edges;

void vertex() {
	mat4 piece = MODEL_MATRIX;
	own = INSTANCE_CUSTOM.y;
	float age = now - INSTANCE_CUSTOM.x;
	float life = clamp(age / INSTANCE_CUSTOM.z, 0.0, 1.0);
	float size = piece[2].x * (1.0 - life * life) * step(0.0, age) * step(life, 0.999);
	vec3 axis = normalize(vec3(sin(own * 40.0), cos(own * 70.0), sin(own * 90.0 + 1.0)));
	float turn = own * 20.0 + age * mix(6.0, 22.0, fract(own * 7.0));
	vec3 p = VERTEX * cos(turn) + cross(axis, VERTEX) * sin(turn) + axis * dot(axis, VERTEX) * (1.0 - cos(turn));
	edges = COLOR.rgb;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = shed_place(piece, age) + p * size;
}

void fragment() {
	float line = 1.0 - min(min(edges.r, edges.g), edges.b) * 3.0;
	ALBEDO = crystal(line, fract(own * 17.0 + UV2.x), UV * 0.3 + own, 0.5, 0.3);
}
