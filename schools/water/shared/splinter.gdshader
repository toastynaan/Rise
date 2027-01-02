// A splinter of clear ice that flies off and tumbles. A fast one, in the wind of a
// Blizzard, flies point first. It lies still on the ground, and melts. Made for the crystal of FrostLook.get_shard(). Used in water_shed.tscn.
shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "res://shaders/paint.gdshaderinc"
#include "res://schools/shared/shed_place.gdshaderinc"

// In m/s. From here on a splinter does not tumble.
const float FAST = 9.5;

varying flat float own;

mat3 turned_about(vec3 pole, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	float t = 1.0 - c;
	return mat3(vec3(t * pole.x * pole.x + c, t * pole.x * pole.y + s * pole.z, t * pole.x * pole.z - s * pole.y),
		vec3(t * pole.x * pole.y - s * pole.z, t * pole.y * pole.y + c, t * pole.y * pole.z + s * pole.x),
		vec3(t * pole.x * pole.z + s * pole.y, t * pole.y * pole.z - s * pole.x, t * pole.z * pole.z + c));
}

void vertex() {
	mat4 piece = MODEL_MATRIX;
	own = INSTANCE_CUSTOM.y;
	float age = now - INSTANCE_CUSTOM.x;
	float life = clamp(age / INSTANCE_CUSTOM.z, 0.0, 1.0);
	float alive = step(0.0, age) * step(life, 0.999);
	vec3 place = shed_place(piece, age);
	vec3 pole = normalize(vec3(own - 0.5, fract(own * 7.0) - 0.3, fract(own * 13.0) - 0.5));
	// It slows down as it lands.
	float spun = own * 20.0 + 9.0 * (1.0 - exp(-max(age, 0.0) * 2.2));
	vec3 p = turned_about(pole, spun) * (VERTEX * vec3(2.3, 2.3, 1.0));
	if (length(piece[0].xyz) > FAST) {
		vec3 back = -normalize(piece[0].xyz);
		vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), back));
		p = mat3(side, cross(back, side), back) * (turned_about(vec3(0.0, 0.0, 1.0), spun) * (VERTEX * vec3(1.9, 1.9, 1.5)));
	}
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = place + p * piece[2].x * alive * (1.0 - smoothstep(0.7, 1.0, life));
}

void fragment() {
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	face = dot(face, VIEW) < 0.0 ? -face : face;
	vec3 way = normalize((INV_VIEW_MATRIX * vec4(face, 0.0)).xyz);
	float light = dot(way, vec3(-0.404, 0.788, 0.465)) * 0.5 + 0.5;
	vec3 tone = mix(vec3(0.03, 0.24, 0.80), vec3(0.20, 0.64, 1.0), smoothstep(0.2, 0.5, light));
	tone = mix(tone, vec3(0.78, 0.95, 1.0) * 1.15, smoothstep(0.62, 0.85, light));
	float ridge = min(UV.x, 1.0 - UV.x);
	ALBEDO = mix(tone, vec3(1.15), 1.0 - smoothstep(0.0, max(fwidth(UV.x) * 1.3, 0.04), ridge));
}
