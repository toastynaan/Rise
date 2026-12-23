// A ball of trapped lightning. The middle is clear enough to see the crowd
// through it, and all of it clears away in front of the camera. Used by
// BallLook.
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.25);
uniform vec3 deep : source_color = vec3(0.35, 0.45, 1.0);
// 0 to 1: how much life it has left.
uniform float charge = 1.0;

varying vec3 local;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(cell), hash(cell + vec3(1.0, 0.0, 0.0)), f.x), mix(hash(cell + vec3(0.0, 1.0, 0.0)), hash(cell + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash(cell + vec3(0.0, 0.0, 1.0)), hash(cell + vec3(1.0, 0.0, 1.0)), f.x), mix(hash(cell + vec3(0.0, 1.0, 1.0)), hash(cell + vec3(1.0)), f.x), f.y), f.z);
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float beat = floor(TIME * 10.0);
	vec3 at = normalize(local) * 2.6;
	float web = abs(noise(at + vec3(beat * 0.71, TIME, beat * 0.37)) - 0.5);
	float fine = abs(noise(at * 2.2 - vec3(beat * 0.3, beat * 0.9, 0.0)) - 0.5);
	float vein = smoothstep(0.045, 0.0, web) + 0.5 * smoothstep(0.05, 0.0, fine);
	float heart = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 9.0);
	ALBEDO = mix(deep, tint, clamp(rim * 0.4 + vein + heart, 0.0, 1.0)) + vec3(0.5) * vein * vein;
	ALPHA = clamp(rim * 0.5 + vein * 0.75 + heart * 0.55, 0.0, 1.0) * mix(0.45, 1.0, charge) * smoothstep(1.5, 4.5, length(VERTEX));
}
