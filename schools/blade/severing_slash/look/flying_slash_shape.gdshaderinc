// The line of a flying slash, for what one sees of it and for its shadow.
//
// It is a long thin line with a small arc toward the enemy, sharp at both ends. It
// lies level or diagonal. Its thickness always turns to whoever looks at it, so it
// stays a line from everywhere. One strip of the mesh is the slash. The other two
// are the cuts it leaves behind for a moment. UV.x runs along a strip, UV.y across
// it, UV2.x is its number.

// x  0 when it leaves the blade, 1 once it is drawn, then it closes until 2
// y  half its length in meters
// z  a number of its own
// w  1 or -1: from which end it is drawn
instance uniform vec4 slash_now = vec4(1.0, 2.0, 0.0, 1.0);

// All in half lengths. The arc goes toward the enemy and a little up. More of it
// and the line looks like an arch that stands on the grass.
const float ARC = 0.2;
const float RISE = 0.045;
const float LAG = 0.3;
const float REACH = 0.22;

// s along the line from -1 to 1, and how far above it.
varying vec2 place;
varying float echo;
// How far it is from the eye here, in meters.
varying float eye_distance;

vec3 get_place(float s, float back) {
	float x = 1.0 - s * s;
	return vec3(s * slash_now.w, RISE * x, -ARC * x + back);
}

// Where a corner of the mesh is on the line.
vec2 get_spot(vec2 uv) {
	return vec2((uv.x * 2.0 - 1.0) * 1.02, (0.5 - uv.y) * 2.0 * REACH);
}

vec3 get_corner(mat4 to_view, vec2 spot, float number) {
	float back = number * LAG * clamp(slash_now.x, 0.0, 1.0);
	vec3 here = (to_view * vec4(get_place(spot.x, back), 1.0)).xyz;
	// Like a flat pen: one direction for the whole stroke. If it followed the curve
	// it would curl up where the line points at the eye.
	vec3 left = (to_view * vec4(get_place(-1.0, back), 1.0)).xyz;
	vec3 right = (to_view * vec4(get_place(1.0, back), 1.0)).xyz;
	vec3 side = normalize(cross(left + right, right - left));
	// Its sharp edge is in front.
	vec3 front = (to_view * vec4(0.0, 0.6, -1.0, 0.0)).xyz;
	side *= mix(-1.0, 1.0, step(0.0, dot(side, front)));
	return here + side * spot.y * slash_now.y;
}

// How thick it is at s, from 0 to 1. It is drawn from one end to the other, and has
// two points all the while.
float get_thickness(float s) {
	float drawn = mix(0.25, 1.0, clamp(slash_now.x, 0.0, 1.0));
	float u = clamp((s * 0.5 + 0.5) / drawn, 0.0, 1.0);
	float closing = 1.0 - clamp(slash_now.x - 1.0, 0.0, 1.0);
	return pow(4.0 * u * (1.0 - u), 1.5) * closing;
}
