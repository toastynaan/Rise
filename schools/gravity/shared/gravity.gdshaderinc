// The colours of gravity: near black where it pulls, indigo around that, periwinkle
// light, and a white edge. Everything in schools/gravity/ is painted with these.
//
// The indigo also darkens what is behind it. Light that is only added to the
// picture vanishes on sunny grass.

const vec3 GRAVITY_DARK = vec3(0.004, 0.005, 0.03);
const vec3 GRAVITY_DEEP = vec3(0.022, 0.036, 0.46);
const vec3 GRAVITY_MID = vec3(0.17, 0.25, 1.0);
const vec3 GRAVITY_CORE = vec3(0.86, 0.9, 1.0);

float gravity_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float gravity_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(gravity_hash(cell), gravity_hash(cell + vec2(1.0, 0.0)), f.x), mix(gravity_hash(cell + vec2(0.0, 1.0)), gravity_hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// Lays a colour over what is there. `done` holds colour times cover, and cover.
vec4 gravity_over(vec4 done, vec3 color, float cover) {
	return vec4(color * cover, cover) + done * (1.0 - cover);
}

// The colours for a number from 0 (nothing) to 1 (white).
vec4 gravity_heat(float heat) {
	vec4 done = gravity_over(vec4(0.0), GRAVITY_DEEP, smoothstep(0.0, 0.45, heat) * 0.6);
	done = gravity_over(done, GRAVITY_MID * 1.3, smoothstep(0.3, 0.75, heat) * 0.85);
	return gravity_over(done, GRAVITY_CORE * 1.9, smoothstep(0.68, 1.0, heat));
}
