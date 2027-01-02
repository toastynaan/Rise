// A band that follows a line of points and always shows its flat side to the
// camera. It starts where its node is, in the head, and KindledFire bends the
// points, which are measured from there. The last one is the tip. Both the fire
// and the smoke are painted on such a band.
//
// UV.x goes across, UV.y from the head (0) to the tip (1).

const int SPINE = 8;
uniform vec3 spine[SPINE];
// Half the width of the band, in meters.
uniform float wide = 0.4;
uniform float tall = 0.6;
// 1 burns in full, 0 is gone.
uniform float strength : hint_range(0.0, 1.0) = 1.0;
// Closer to the camera than this it fades, so that it never fills the screen.
uniform float clears_at = 2.0;

vec3 spine_at(float share) {
	float at = clamp(share, 0.0, 1.0) * float(SPINE - 1);
	int n = min(int(at), SPINE - 2);
	return mix(spine[n], spine[n + 1], at - float(n));
}

vec3 strip_corner(vec2 uv, vec3 root, vec3 camera, vec3 camera_right, float behind) {
	vec3 middle = root + spine_at(uv.y);
	vec3 along = normalize(spine_at(uv.y + 0.12) - spine_at(uv.y - 0.12) + vec3(0.0, 0.0001, 0.0));
	vec3 toward = normalize(camera - middle);
	vec3 side = cross(along, toward);
	// Right above him the band would stand on its edge.
	float flat_on = length(side);
	side = normalize(mix(camera_right * sign(dot(side, camera_right) + 0.0001), side / max(flat_on, 0.001), smoothstep(0.1, 0.5, flat_on)));
	if (dot(side, camera_right) < 0.0) {
		side = -side;
	}
	return middle + side * (uv.x * 2.0 - 1.0) * wide - toward * behind;
}

// 0 right at the camera, 1 from `clears_at` on.
float far_enough(float away) {
	return smoothstep(clears_at * 0.45, clears_at, away);
}
