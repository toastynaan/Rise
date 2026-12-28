// A curtain of flame on an open cylinder: the ring of a nova, a pillar, a
// tornado. Used by FireLook.wall().
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.8, 0.1, 0.015);
uniform vec3 mid_color : source_color = vec3(1.0, 0.38, 0.05);
uniform vec3 core_color : source_color = vec3(1.0, 0.86, 0.5);
// How wide around it is, in tongues of flame.
uniform float girth = 8.0;
uniform float speed = 2.2;
// Turns the flames around the axis as they rise.
uniform float twist = 0.0;
// 0 burns out toward the top, 1 burns at its full height.
uniform float fullness = 0.0;
uniform float opacity = 1.0;
uniform float brightness = 1.0;
uniform float seed = 0.0;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(hash(cell), hash(cell + vec3(1.0, 0.0, 0.0)), f.x), mix(hash(cell + vec3(0.0, 1.0, 0.0)), hash(cell + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float high = mix(mix(hash(cell + vec3(0.0, 0.0, 1.0)), hash(cell + vec3(1.0, 0.0, 1.0)), f.x), mix(hash(cell + vec3(0.0, 1.0, 1.0)), hash(cell + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(low, high, f.z);
}

void fragment() {
	float height = clamp(1.0 - UV.y * 2.0, 0.0, 1.0);
	float angle = UV.x * TAU + twist * (height + TIME * 0.9);
	vec3 around = vec3(cos(angle), sin(angle), 0.0) * girth / TAU;
	float time = TIME * speed + seed * 7.0;
	float low = noise(around + vec3(seed, 0.0, height * 1.6 - time));
	float fine = noise(around * 2.7 + vec3(0.0, seed, height * 4.0 - time * 1.7));
	float wave = low * 0.66 + fine * 0.34;
	float top = mix(1.0 - height * 0.95, 1.0 - smoothstep(0.75, 1.0, height) * 0.8, fullness);
	float heat = (wave * 0.95 + top * 0.6 - 0.66 - fullness * 0.12) * 2.1;
	heat = min(heat, 0.55 + top * 0.55) * smoothstep(0.0, 0.18, top);
	// Tongues taper at the foot and at the outline of a round shape.
	heat -= (1.0 - smoothstep(0.0, 0.06, height)) * 0.5;
	heat -= (1.0 - smoothstep(0.0, 0.42, abs(dot(NORMAL, VIEW)))) * 0.55;
	heat -= (1.0 - opacity) * (0.45 + 0.9 * fine);
	// Flames right before the camera burn low, or they would fill the view.
	heat -= (1.0 - smoothstep(2.5, 8.5, length(VERTEX))) * 0.62;
	vec4 done = paint(heat, deep_color * 0.2, deep_color, mid_color, core_color * (0.55 + 0.7 * brightness));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
