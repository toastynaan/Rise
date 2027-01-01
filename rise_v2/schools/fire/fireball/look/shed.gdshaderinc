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

// Yellow at 1, then orange, rust, brown, and at 0 the purple of cold smoke.
vec3 fire_color(float heat, float glow) {
	vec3 tone = mix(vec3(0.105, 0.058, 0.062), vec3(0.17, 0.034, 0.012), smoothstep(0.14, 0.2, heat));
	tone = mix(tone, vec3(0.41, 0.05, 0.003), smoothstep(0.3, 0.37, heat));
	tone = mix(tone, vec3(1.0, 0.17, 0.006), smoothstep(0.48, 0.58, heat));
	tone = mix(tone, vec3(1.0, 0.42, 0.014) * mix(1.0, glow, 0.4), smoothstep(0.66, 0.76, heat));
	return mix(tone, vec3(1.0, 0.87, 0.11) * glow, smoothstep(0.84, 0.95, heat));
}
