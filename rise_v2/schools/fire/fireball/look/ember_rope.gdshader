// A burning chunk on a long rope of cinders. The rope lies exactly where the
// chunk has been, so it bends and trails as the chunk really flew.
// Made for a CylinderMesh of radius 1 and height 2 with many rings.
// Used in fireball_trail.tscn. How they move is in shed.gdshaderinc.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"
#include "res://schools/fire/fireball/look/shed.gdshaderinc"

uniform float glow : hint_range(0.5, 3.0) = 1.3;
// How thick the rope is, next to the head of the chunk.
uniform float rope_width : hint_range(0.05, 1.0) = 0.72;
uniform float waver : hint_range(0.0, 2.0) = 0.55;

varying float rear;
varying vec2 skin;
varying flat float life;

void vertex() {
	mat4 piece = MODEL_MATRIX;
	float own = INSTANCE_CUSTOM.y;
	float age = now - INSTANCE_CUSTOM.x;
	life = clamp(age / INSTANCE_CUSTOM.z, 0.0, 1.0);
	float alive = step(0.0, age) * step(life, 0.999);
	float size = piece[2].x * alive * (1.0 - life * life * life);
	rear = pow(clamp(0.5 - VERTEX.y * 0.5, 0.0, 1.0), 1.7);
	float then = age - rear * piece[1].z;
	vec3 place = shed_place(piece, then);
	vec3 way = shed_place(piece, then + 0.01) - place;
	way = length(way) > 0.0001 ? normalize(way) : normalize(piece[0].xyz + vec3(0.0001));
	vec3 side = normalize(cross(way, abs(way.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, way);
	// What has burnt away stays where it was: knots and bends belong to a
	// moment of the flight, not to a place on the rope.
	float moment = max(then, 0.0) * 60.0 + own * 50.0;
	float knots = 0.45 + 1.0 * paint_noise(vec2(moment * 0.9, VERTEX.x * 1.5 + own * 9.0));
	float head = sqrt(max(1.0 - pow(1.0 - min(rear / 0.11, 1.0), 2.0), 0.0)) * (1.0 - smoothstep(0.1, 0.24, rear));
	float rope = rope_width * knots * smoothstep(0.06, 0.16, rear) * (1.0 - rear * rear * rear);
	float width = size * max(head, rope);
	vec2 bend = vec2(sin(moment * 0.31), cos(moment * 0.23 + 1.0)) * waver * size * smoothstep(0.0, 0.5, rear);
	skin = vec2(moment, atan(VERTEX.z, VERTEX.x) * 1.5);
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = place + side * (VERTEX.x * width + bend.x) + up * (VERTEX.z * width + bend.y);
}

void fragment() {
	float grain = paint_noise(skin * vec2(1.1, 1.6));
	float heat = mix(1.0, 0.6, smoothstep(0.06, 0.3, rear)) - rear * 0.4 - life * life * 0.55;
	heat += (grain - 0.5) * 0.34 * smoothstep(0.05, 0.2, rear);
	if (grain < rear * 1.2 - 0.62) {
		discard;
	}
	ALBEDO = fire_color(heat, glow);
}
