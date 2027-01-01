// A ball of fire with a bright heart, dark crust and soft edge. As `burnt`
// goes from 0 to 1 it breaks up into smoke. Used by FireLook.ball().
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.55, 0.06, 0.01);
uniform vec3 mid_color : source_color = vec3(1.0, 0.36, 0.05);
uniform vec3 core_color : source_color = vec3(1.0, 0.88, 0.55);
uniform float burnt = 0.0;
uniform float brightness = 1.0;
uniform float opacity = 1.0;
// How fine its surface is. Larger balls want more.
uniform float grain = 2.0;
uniform float seed = 0.0;
// 1 for blasts: the middle opens as it burns up, and it is thin near the
// camera, so the fight behind it stays in view.
uniform float blast = 0.0;

varying vec3 rest;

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

void vertex() {
	rest = VERTEX;
}

void fragment() {
	vec3 flow = rest * grain + vec3(seed, -TIME * 1.6, seed * 2.0);
	float wave = noise(flow) * 0.6 + noise(flow * 2.6 + 4.0) * 0.4;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// White in the heart, then gold, then red, then soot at a torn outline.
	float heat = facing * 1.05 + (wave - 0.5) * 0.85;
	heat -= burnt * (0.55 + 1.1 * wave);
	float far = length(VERTEX);
	// A blast opens in its middle, so the fight behind it stays in view.
	float open = blast * smoothstep(0.1, 0.7, burnt) * smoothstep(0.45, 1.0, facing + (wave - 0.5) * 0.6);
	heat *= 1.0 - open;
	heat -= blast * (1.0 - smoothstep(3.0, 9.0, far)) * 0.45 + (1.0 - smoothstep(1.0, 3.5, far)) * 0.5;
	vec4 done = paint(heat * opacity, deep_color * 0.2, deep_color, mid_color, core_color * (0.75 + 0.55 * brightness));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
