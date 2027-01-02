// Wet blood that has a shape: leeches, drops, hands, the tide, and everything that
// a Blood Fusion makes of blood. See BloodLook.liquid().
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

#include "res://schools/blood/shared/blood.gdshaderinc"

// A Fusion may colour it differently.
uniform vec3 deep : source_color = vec3(0.25, 0.01, 0.01);
uniform vec3 bright : source_color = vec3(0.50, 0.03, 0.02);
// How much light it gives.
uniform float glow = 0.2;
// How far the surface swells in and out, in meters.
uniform float wobble = 0.0;
// How far the body bends from side to side along its length.
uniform float wriggle = 0.0;
// 1 is whole. Toward 0 it breaks up into drops and is gone.
uniform float solid = 1.0;
// Above 0 its dark outline is left out, so that no threads of it stay when it tears.
uniform float open_edge = 0.0;

varying vec3 place;

float lumps(vec3 p) {
	return mix(paint_noise(p.xy + p.z * 0.7), paint_noise(p.zy * 1.3 - p.x * 0.6 + 5.0), 0.5);
}

void vertex() {
	float phase = NODE_POSITION_WORLD.x * 3.0 + NODE_POSITION_WORLD.z * 2.0;
	place = VERTEX;
	VERTEX += NORMAL * wobble * (lumps(VERTEX * 5.0 + vec3(0.0, TIME * 3.0, phase * 0.2)) - 0.4) * 2.0;
	VERTEX.x += sin(VERTEX.y * 11.0 + TIME * 16.0 + phase) * wriggle;
}

void fragment() {
	if (dot(NORMAL, VIEW) < open_edge) {
		discard;
	}
	if (solid < 1.0 && lumps(place * 7.0) * 0.8 + lumps(place * 19.0) * 0.2 > solid) {
		discard;
	}
	vec2 flow = vec2(place.y * 1.3 - TIME * 0.5, atan(place.z, place.x) * 0.16 + length(place.xz) * 0.3);
	ALBEDO = blood_body(NORMAL, VIEW, flow, deep, bright, bright * 1.6 + vec3(0.35, 0.0, 0.0), 1.0 + 0.35 * min(glow, 2.0));
}
