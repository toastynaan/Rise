// The white wolves of the Spirit of Winter Fusion, large and small, in one
// batch. The mesh stands still and looks along -Z. This shader bends it: a
// gallop, a raised head, an open jaw. See WolfView.
// UV2.x   the part a point belongs to: 0 chest, 1 hips, 2 head, 3 jaw,
//         4 and 5 forelegs, 6 and 7 hind legs, 8 tail
// UV2.y   0 fur, 0.5 dark, 1 glows
// INSTANCE_CUSTOM  x = stride in radians, y = how much of it is there,
//                  z = how fast it runs (0 to 1), w = seed
// COLOR   r = head raised, g = jaw open, b = pale
shader_type spatial;
render_mode cull_back;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 fur : source_color = vec3(0.64, 0.74, 0.88);
uniform vec3 shade : source_color = vec3(0.2, 0.31, 0.5);
uniform vec3 dark : source_color = vec3(0.07, 0.1, 0.16);
uniform vec3 light : source_color = vec3(0.45, 0.9, 1.0);

const vec3 SPINE = vec3(0.0, 1.15, 0.1);
const vec3 NECK = vec3(0.0, 1.28, -0.62);
const vec3 JAW = vec3(0.0, 1.6, -1.2);
const vec3 TAIL = vec3(0.0, 1.22, 0.92);
const float KNEE = 0.55;

varying vec3 rest;
varying flat vec4 pose;
varying flat vec2 mark;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

// Turns around the X axis. More is nose up, or a foot forward.
void bend(inout vec3 point, inout vec3 normal, vec3 pivot, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	point -= pivot;
	point = vec3(point.x, point.y * c - point.z * s, point.y * s + point.z * c) + pivot;
	normal = vec3(normal.x, normal.y * c - normal.z * s, normal.y * s + normal.z * c);
}

void vertex() {
	pose = vec4(INSTANCE_CUSTOM.y, COLOR.b, INSTANCE_CUSTOM.w, 0.0);
	mark = UV2;
	rest = VERTEX;
	float stride = INSTANCE_CUSTOM.x;
	float run = INSTANCE_CUSTOM.z;
	int part = int(UV2.x + 0.5);
	float curl = sin(stride + 0.6) * run;
	if (part >= 4 && part <= 7) {
		bool is_fore = part < 6;
		float beat = stride + (is_fore ? 0.0 : PI) + (part % 2 == 0 ? 0.0 : 0.55);
		float swing = sin(beat) * (is_fore ? 0.95 : 0.9) * run;
		// A leg folds while it comes forward.
		float fold = max(cos(beat), 0.0) * 1.25 * run;
		float below = smoothstep(KNEE + 0.06, KNEE - 0.06, rest.y);
		bend(VERTEX, NORMAL, vec3(rest.x, KNEE, is_fore ? -0.52 : 0.72), fold * below * (is_fore ? -1.0 : -0.8));
		bend(VERTEX, NORMAL, vec3(rest.x, 1.05, is_fore ? -0.52 : 0.66), -swing);
	}
	if (part == 3) {
		bend(VERTEX, NORMAL, JAW, -COLOR.g * 0.6);
	}
	if (part == 2 || part == 3) {
		bend(VERTEX, NORMAL, NECK, COLOR.r * 0.95 - curl * 0.14 - run * 0.12);
	}
	if (part == 8) {
		float out_there = max(rest.z - TAIL.z, 0.0);
		VERTEX.x += sin(TIME * 3.0 + stride * 0.5 + INSTANCE_CUSTOM.w * 9.0) * 0.22 * out_there;
		bend(VERTEX, NORMAL, TAIL, -0.35 * run + curl * 0.2);
	}
	// The back closes and opens like a bow.
	if (part == 1 || part >= 6) {
		bend(VERTEX, NORMAL, SPINE, curl * 0.3);
	}
	bend(VERTEX, NORMAL, SPINE, -cos(stride) * 0.11 * run);
	VERTEX.y += (0.5 + 0.5 * cos(stride * 1.0 + 2.6)) * 0.2 * run;
}

void fragment() {
	float grain = hash(floor(rest * 22.0) + pose.z);
	// It comes and goes as blown snow.
	if (hash(floor(rest * 46.0) + 3.0) >= pose.x) {
		discard;
	}
	float under = hard(1.05, rest.y + (grain - 0.5) * 0.35) * 0.65 + hard(1.3, rest.y + (grain - 0.5) * 0.3) * 0.35;
	vec3 color = mix(shade, fur, clamp(0.25 + 0.75 * under, 0.0, 1.0)) ;
	float rim = hard(0.62, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
	vec3 shine = light * rim * 0.4 + color * 0.12;
	if (mark.y > 0.75) {
		color = light;
		shine = light * 3.0;
	} else if (mark.y > 0.25) {
		color = dark;
		shine = vec3(0.0);
	}
	ALBEDO = color;
	EMISSION = shine + light * pose.y * (0.1 + rim * 0.9);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
