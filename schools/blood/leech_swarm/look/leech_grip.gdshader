// A leech that drinks: fat at the mouth, and a thin tail that whips about behind it.
// The same blood as liquid.gdshader. Used by leech_grip.gd, whose mesh is a straight
// tube along +Z: UV.y runs from the mouth to the tip of the tail.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

#include "res://schools/blood/shared/blood.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.33, 0.0, 0.03);
uniform vec3 bright : source_color = vec3(0.67, 0.02, 0.05);

// Seconds since it bit, how far the gulp has come down the body (above 1: none), to
// which side the tail bends, and a number of its own.
instance uniform vec4 grip_now = vec4(1.0, 2.0, 1.0, 0.0);

varying vec3 place;

void vertex() {
	float along = UV.y;
	float age = grip_now.x;
	place = VERTEX;
	float gulp = exp(-pow((along - grip_now.y * 0.6) * 9.0, 2.0)) * step(grip_now.y, 1.0);
	VERTEX.xy *= 1.0 + 0.38 * gulp + 0.05 * sin(age * 9.0 + along * 12.0);
	// It strains while it is fresh, and the tail never rests.
	float strain = 1.0 + 1.2 * exp(-age * 2.5);
	float loose = along * along;
	VERTEX.x += loose * (0.34 * grip_now.z + 0.16 * strain * sin(age * 15.0 - along * 5.5 + grip_now.w));
	VERTEX.y += loose * (-0.3 + 0.11 * strain * cos(age * 12.0 - along * 4.5 + grip_now.w * 2.0)) + 0.1 * sin(along * PI);
}

void fragment() {
	vec2 flow = vec2(place.z * 1.3 - TIME * 0.5, atan(place.y, place.x) * 0.16 + length(place.xy) * 0.3);
	ALBEDO = blood_body(NORMAL, VIEW, flow, deep, bright, bright * 1.6 + vec3(0.35, 0.0, 0.0), 1.1);
}
