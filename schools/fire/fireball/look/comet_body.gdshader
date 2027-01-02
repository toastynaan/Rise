// The body of a Fireball: fire that is blown back by its flight. Two cards along its way
// burn with the flame of the whole school, a wide one and a short white-hot one. They turn around that way
// to the camera, so it is round from every side. The nose points along -Z. Made for
// FlameMeshes.ring(1, 2). Used in fireball_look.tscn.
// All lengths are in halves of its width.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/fire/shared/flame.gdshaderinc"

uniform float body_length : hint_range(3.0, 14.0) = 8.0;
// How far its tip is ahead of the place where it hits.
uniform float ahead : hint_range(0.0, 4.0) = 1.8;
uniform float girth : hint_range(0.5, 6.0) = 3.2;
instance uniform float seed = 0.0;
// 0 when just thrown, 1 when it has its whole length.
instance uniform float stretch = 1.0;

varying flat float core;

void vertex() {
	core = UV2.x;
	float far = (1.0 - UV.y) * mix(2.8, body_length, stretch) * mix(1.0, 0.55, core);
	vec3 middle = (MODELVIEW_MATRIX * vec4(0.0, 0.0, far - ahead, 1.0)).xyz;
	vec3 way = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz;
	vec3 side = cross(way, normalize(middle));
	// Straight from behind, it is a round ball.
	side = length(side) > 0.02 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	float wide = length(MODELVIEW_MATRIX[0].xyz) * girth * mix(1.0, 0.6, core);
	// Seen along its way the card would be a line: it always keeps some height.
	vec3 up = normalize(cross(normalize(middle), side));
	float flat_on = abs(dot(normalize(way), normalize(middle)));
	vec3 place = middle + side * (UV.x * 2.0 - 1.0) * wide + up * (0.5 - UV.y) * -wide * flat_on * sign(dot(up, way) + 0.0001) * -1.4;
	MODELVIEW_MATRIX = mat4(1.0);
	VERTEX = place;
}

void fragment() {
	vec4 done = flame(UV, vec2(0.45, 1.5) * mix(1.0, 0.7, core), fract(seed + core * 0.37), TIME * 2.2, 0.0);
	// The nose is the hottest.
	done.rgb *= mix(1.0, 1.35, smoothstep(0.55, 1.0, UV.y));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
