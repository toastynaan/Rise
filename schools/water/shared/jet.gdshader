// A splinter of water that is thrown through the air: a point in front, thick behind it,
// and torn at its end. It lies where its head has been, so it bends as it really flew.
// Made for a CylinderMesh of radius 1 and height 2 with many rings. Used in
// water_shed.tscn.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

#include "res://schools/water/shared/water.gdshaderinc"
#include "res://schools/shared/shed_place.gdshaderinc"

uniform float dark : hint_range(0.0, 1.0) = 0.0;

varying float rear;
varying float left;
varying flat float own;

void vertex() {
	mat4 piece = MODEL_MATRIX;
	own = INSTANCE_CUSTOM.y;
	float age = now - INSTANCE_CUSTOM.x;
	float life = clamp(age / INSTANCE_CUSTOM.z, 0.0, 1.0);
	float alive = step(0.0, age) * step(life, 0.999);
	rear = clamp(0.5 - VERTEX.y * 0.5, 0.0, 1.0);
	float then = age - rear * piece[1].z;
	vec3 place = shed_place(piece, then);
	vec3 way = shed_place(piece, then + 0.01) - place;
	way = length(way) > 0.0001 ? normalize(way) : normalize(piece[0].xyz + vec3(0.0001));
	vec3 side = normalize(cross(way, abs(way.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, way);
	float moment = max(then, 0.0) * 18.0 + own * 50.0;
	float bumps = paint_noise(vec2(moment, own * 9.0));
	left = bumps + 0.75 - life * 1.4 - rear * 0.25;
	float front = pow(clamp(rear * 2.4, 0.0, 1.0), 0.75);
	float width = piece[2].x * alive * front * (0.65 + 0.7 * bumps) * (1.0 - smoothstep(0.5, 1.0, rear)) * smoothstep(0.0, 0.3, left);
	vec3 out_way = side * VERTEX.x + up * VERTEX.z;
	NORMAL = normalize((VIEW_MATRIX * vec4(out_way, 0.0)).xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = place + out_way * width;
}

void fragment() {
	if (left < 0.02) {
		discard;
	}
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	vec3 tone = mix(water_aqua(dark), water_pale(dark), step(0.45, own));
	tone = mix(tone, water_foam(dark), smoothstep(0.35, 0.0, rear) * 0.6);
	tone *= mix(0.55, 1.05, smoothstep(0.0, 0.8, facing));
	ALBEDO = tone;
}
