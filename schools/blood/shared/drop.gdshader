// A loose drop of blood. It is drawn out along its way, and lies flat once it is on
// the ground. Made for a SphereMesh of radius 1. Used in blood_shed.tscn.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

#include "res://schools/blood/shared/blood.gdshaderinc"
#include "res://schools/shared/shed_place.gdshaderinc"

// It is drawn out this much longer for each m/s.
uniform float drawn_out = 0.16;

varying vec2 skin;

void vertex() {
	mat4 piece = MODEL_MATRIX;
	float own = INSTANCE_CUSTOM.y;
	float age = now - INSTANCE_CUSTOM.x;
	float life = clamp(age / INSTANCE_CUSTOM.z, 0.0, 1.0);
	float alive = step(0.0, age) * step(life, 0.999);
	float size = piece[2].x * alive * (1.0 - life * life * life);
	vec3 place = shed_place(piece, age);
	vec3 pace = (shed_place(piece, age + 0.01) - place) * 100.0;
	float lies = 1.0 - smoothstep(0.02, 0.06, place.y - piece[2].y);
	float fast = length(pace);
	vec3 way = fast > 0.05 ? pace / fast : vec3(0.0, 1.0, 0.0);
	float along = dot(VERTEX, way);
	vec3 p = VERTEX + way * along * min(fast * drawn_out, 3.2) * (1.0 - lies);
	// It is thick in front and ends in a point.
	p -= (VERTEX - way * along) * smoothstep(0.3, -1.0, along) * 0.75 * (1.0 - lies);
	p *= mix(vec3(1.0), vec3(1.7, 0.12, 1.7), lies);
	skin = vec2(along + own * 20.0, VERTEX.x * 0.3);
	NORMAL = normalize((VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = place + p * size;
}

void fragment() {
	ALBEDO = blood_small(normalize(NORMAL), VIEW, paint_noise(skin * vec2(3.0, 8.0)));
}
