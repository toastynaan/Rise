// A string of blood that is thrown through the air. It lies exactly where its head
// has been, so it bends as it really flew. As it ages it thins out between its
// beads and tears into drops. Made for a CylinderMesh of radius 1 and height 2 with
// many rings. Used in blood_shed.tscn for the strings and for the jets.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

#include "res://schools/blood/shared/blood.gdshaderinc"
#include "res://schools/shared/shed_place.gdshaderinc"

// How thick it is behind its head.
uniform float body_width : hint_range(0.05, 1.5) = 0.6;
// 1 ends in a point in front, like a jet. 0 has a round drop there.
uniform float pointed : hint_range(0.0, 1.0) = 0.0;
uniform float waver : hint_range(0.0, 2.0) = 0.5;

varying vec2 skin;
varying float left;

void vertex() {
	mat4 piece = MODEL_MATRIX;
	float own = INSTANCE_CUSTOM.y;
	float age = now - INSTANCE_CUSTOM.x;
	float life = clamp(age / INSTANCE_CUSTOM.z, 0.0, 1.0);
	float alive = step(0.0, age) * step(life, 0.999);
	float size = piece[2].x * alive;
	float rear = clamp(0.5 - VERTEX.y * 0.5, 0.0, 1.0);
	float then = age - rear * piece[1].z;
	vec3 place = shed_place(piece, then);
	vec3 way = shed_place(piece, then + 0.01) - place;
	way = length(way) > 0.0001 ? normalize(way) : normalize(piece[0].xyz + vec3(0.0001));
	vec3 side = normalize(cross(way, abs(way.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, way);
	float moment = max(then, 0.0) * 22.0 + own * 50.0;
	float beads = paint_noise(vec2(moment, own * 9.0));
	float head = sqrt(max(1.0 - pow(1.0 - min(rear / 0.13, 1.0), 2.0), 0.0)) * (1.0 - smoothstep(0.13, 0.27, rear)) * (1.0 - pointed);
	float front = mix(smoothstep(0.1, 0.2, rear), pow(clamp(rear * 2.6, 0.0, 1.0), 0.8), pointed);
	float strand = body_width * front * (0.5 + beads) * (1.0 - smoothstep(0.55, 1.0, rear) * (1.0 - pointed * 0.6));
	// What is thin tears first.
	left = beads + 0.5 * head + 0.72 - life * 1.35;
	float width = size * max(head * (1.0 - life * life), strand * smoothstep(0.0, 0.3, left));
	vec2 bend = vec2(sin(moment * 0.9), cos(moment * 0.7 + 1.0)) * waver * size * smoothstep(0.1, 0.5, rear);
	skin = vec2(moment * 0.16, atan(VERTEX.z, VERTEX.x) * 0.16);
	vec3 out_way = side * VERTEX.x + up * VERTEX.z;
	NORMAL = normalize((VIEW_MATRIX * vec4(out_way + way * (head > strand ? 0.5 - rear * 4.0 : 0.0), 0.0)).xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = place + out_way * width + side * bend.x + up * bend.y;
}

void fragment() {
	if (left < 0.02) {
		discard;
	}
	ALBEDO = blood_small(normalize(NORMAL), VIEW, paint_noise(skin * vec2(3.0, 8.0)));
}
