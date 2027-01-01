// Small flakes that peel off the Fireball: yellow, orange or burnt black.
// Made for a PrismMesh. Used in fireball_trail.tscn.
// How they move is in shed.gdshaderinc.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://schools/fire/fireball/look/shed.gdshaderinc"

uniform float glow : hint_range(0.5, 3.0) = 1.3;
// This many of them are burnt black.
uniform float burnt : hint_range(0.0, 1.0) = 0.16;

varying flat float heat;

void vertex() {
	mat4 piece = MODEL_MATRIX;
	float own = INSTANCE_CUSTOM.y;
	float age = now - INSTANCE_CUSTOM.x;
	float life = clamp(age / INSTANCE_CUSTOM.z, 0.0, 1.0);
	float size = piece[2].x * (1.0 - life * life) * step(0.0, age) * step(life, 0.999);
	vec3 way = normalize(piece[0].xyz + vec3(0.0001));
	vec3 p = VERTEX * vec3(0.9, 1.2, 0.08);
	// They tumble, each around its own axis.
	vec3 axis = normalize(vec3(sin(own * 40.0), cos(own * 70.0), sin(own * 90.0 + 1.0)));
	float turn = own * 20.0 + age * mix(8.0, 26.0, fract(own * 7.0));
	p = p * cos(turn) + cross(axis, p) * sin(turn) + axis * dot(axis, p) * (1.0 - cos(turn));
	p += way * dot(way, p) * 0.35;
	heat = 1.15 - life * 0.75 - fract(own * 13.0) * 0.3;
	heat *= step(burnt, own);
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = shed_place(piece, age) + p * size;
}

void fragment() {
	ALBEDO = fire_color(heat, glow);
}
