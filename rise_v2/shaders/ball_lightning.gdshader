// A ball of trapped lightning. The middle is clear enough to see the crowd
// through it, and all of it clears away in front of the camera. Used by
// BallLook.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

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
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float beat = floor(TIME * 10.0);
	vec3 at = normalize(local) * 2.6;
	float web = abs(noise(at + vec3(beat * 0.71, TIME, beat * 0.37)) - 0.5);
	float fine = abs(noise(at * 2.2 - vec3(beat * 0.3, beat * 0.9, 0.0)) - 0.5);
	float vein = max(1.25 - web / 0.085, 0.8 - fine / 0.06);
	float heart = (facing - 0.86) * 9.0;
	float shell = 0.66 - abs(facing - 0.2) * 2.6;
	float heat = max(max(vein, heart), shell) * mix(0.6, 1.05, charge);
	heat -= (1.0 - smoothstep(1.0, 2.6, length(VERTEX))) * 0.7;
	vec4 done = paint(heat, deep * 0.12, deep, tint, vec3(1.0, 0.98, 0.85) * 1.35);
	// The inside is dark violet glass, or the ball is lost on bright ground.
	float glass = mix(0.35, 0.62, charge) * smoothstep(1.0, 2.6, length(VERTEX));
	done += vec4(vec3(0.05, 0.025, 0.2) * glass, glass) * (1.0 - done.a);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
