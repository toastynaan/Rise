// How everything that comes off a Fireball moves. Each piece keeps the speed
// it had when it broke off, is slowed by the air and falls by its own weight.
// It is never tied to the ball.
//
// shed_batch.gd packs the numbers of a piece into its instance transform:
//   MODEL_MATRIX[0]  its velocity when it broke off, in m/s
//   MODEL_MATRIX[1]  drag, fall in m/s² (below 0 it rises), seconds its rope lasts
//   MODEL_MATRIX[2]  size in meters, height of the floor
//   MODEL_MATRIX[3]  where it broke off
//   INSTANCE_CUSTOM  when, a number of its own, how long it lives in seconds, kind

#include "res://schools/fire/shared/fire_color.gdshaderinc"

// Set by shed_batch.gd.
uniform float now = 0.0;

vec3 shed_place(mat4 piece, float seconds) {
	float t = max(seconds, 0.0);
	float drag = max(piece[1].x, 0.01);
	float slowed = (1.0 - exp(-drag * t)) / drag;
	vec3 place = piece[3].xyz + piece[0].xyz * slowed;
	place.y -= piece[1].y * (t - slowed) / drag;
	place.y = max(place.y, piece[2].y);
	return place;
}
