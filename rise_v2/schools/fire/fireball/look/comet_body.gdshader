// The body of a Fireball: a long spindle of large glowing plates. Its nose is
// pointed, it is widest in its middle, and its back breaks up into the lumps
// of cinder.gdshader. Made for a SphereMesh of radius 1, which the shader
// stretches: the nose points along -Z. Used in fireball_look.tscn.
// All lengths are in halves of its width.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://schools/fire/fireball/look/plates.gdshaderinc"
#include "res://schools/fire/fireball/look/shed.gdshaderinc"

group_uniforms Shape;
uniform float body_length : hint_range(3.0, 14.0) = 7.4;
// How long the nose is. Lower: blunter.
uniform float nose : hint_range(0.5, 6.0) = 3.7;
// How far its tip is ahead of the place where it hits.
uniform float ahead : hint_range(0.0, 4.0) = 1.8;
uniform float plate_height : hint_range(0.0, 0.5) = 0.16;
group_uniforms Plates;
uniform float plate_size : hint_range(0.3, 3.0) = 0.88;
uniform float crack_width : hint_range(0.0, 0.3) = 0.085;
// How fast the plates are blown back, and how fast the body rolls.
uniform float stream : hint_range(0.0, 40.0) = 9.0;
uniform float roll : hint_range(-12.0, 12.0) = 2.5;
group_uniforms Heat;
uniform float glow : hint_range(0.5, 3.0) = 1.3;
// Up to here it is all yellow.
uniform float hot_until : hint_range(0.0, 10.0) = 3.5;
group_uniforms;
instance uniform float seed = 0.0;
// 0 when just thrown, 1 when it has its whole length.
instance uniform float stretch = 1.0;
// Its path curves, and the body with it. See fireball_look.gd.
instance uniform vec3 path_bend = vec3(0.0);

varying vec3 rest;
varying float along;

float get_length() {
	return mix(2.6, body_length, stretch);
}

float get_girth(float s) {
	float x = min(s / mix(1.4, nose, stretch), 1.0);
	float tip = pow(max(1.0 - (1.0 - x) * (1.0 - x), 0.0), 0.68);
	return tip * mix(1.0, 0.82, smoothstep(nose, body_length, s));
}

vec3 to_plates(vec3 p) {
	float turn = TIME * roll;
	p.xy = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p.xy;
	return (bend_cracks(p * 0.62) / 0.62 + vec3(seed * 7.0, seed * 3.0, -TIME * stream)) / plate_size;
}

void vertex() {
	float share = acos(clamp(VERTEX.y, -1.0, 1.0)) / PI;
	float s = get_length() * pow(share, 1.35);
	vec2 around = length(VERTEX.xz) > 0.0001 ? normalize(VERTEX.xz) : vec2(0.0);
	float girth = get_girth(s);
	float slope = (get_girth(s + 0.05) - get_girth(max(s - 0.05, 0.0))) * 10.0;
	along = s;
	// The plates are longer than they are wide.
	rest = vec3(around * girth, s * 0.62);
	vec2 plate = find_plate(to_plates(rest));
	float lift = smoothstep(0.0, 0.3, plate.x) * (0.3 + plate.y) * plate_height * smoothstep(0.6, 5.0, s);
	// Its very end closes, or one would see into a pipe.
	girth *= 1.0 - smoothstep(0.93, 1.0, share);
	VERTEX = vec3(around * (girth + lift * step(0.01, girth)), s - ahead) + path_bend * s * s;
	NORMAL = normalize(vec3(around, -slope) + vec3(0.0, 0.0, -0.0001));
}

void fragment() {
	vec2 plate = find_plate(to_plates(rest));
	float old = smoothstep(hot_until, body_length, along);
	// The oldest plates have broken off. cinder.gdshader goes on from there.
	if (along > hot_until && plate.y < (along - hot_until - 1.6) * 0.3) {
		discard;
	}
	// The back cools plate by plate, and every plate from its border inward.
	float heat = 1.02 - old * 0.62 + (plate.y - 0.5) * 0.34 * smoothstep(1.5, 4.5, along);
	heat -= (1.0 - smoothstep(0.0, 0.5, plate.x)) * 0.16 * smoothstep(1.8, 4.5, along);
	// The strokes swell and run out, as if drawn with a brush.
	float brush = crack_width * smoothstep(0.1, 0.9, plate_wave(rest * 1.7 + seed));
	heat -= (1.0 - smoothstep(brush * 0.7, brush + 0.012, plate.x)) * mix(0.2, 0.16, old);
	float facing = abs(dot(normalize(NORMAL), VIEW));
	heat -= (1.0 - smoothstep(0.08, 0.42, facing)) * 0.18;
	if (!FRONT_FACING) {
		heat = 0.62 - old * 0.3;
	}
	ALBEDO = fire_color(heat, glow);
}
