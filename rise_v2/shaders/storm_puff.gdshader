// One puff of dark thundercloud on a card that turns to the camera. Used by
// StormPuffs.
// INSTANCE_CUSTOM  x = seed, y = how thick it is, z = light inside it
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 dark : source_color = vec3(0.055, 0.06, 0.09);
uniform vec3 edge : source_color = vec3(0.2, 0.22, 0.3);
uniform vec3 light : source_color = vec3(1.0, 0.82, 0.4);
uniform float opacity = 0.8;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;

varying flat vec4 custom;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	custom = INSTANCE_CUSTOM;
	vec3 origin = MODEL_MATRIX[3].xyz;
	float wide = length(MODEL_MATRIX[0].xyz);
	vec3 side = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(INV_VIEW_MATRIX[1].xyz);
	vec3 world = origin + (side * VERTEX.x + up * VERTEX.y) * wide;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV - 0.5;
	float seed = custom.x * 40.0;
	float curl = noise(p * 4.0 + seed + TIME * 0.15) * 0.6 + noise(p * 9.0 - seed - TIME * 0.3) * 0.4;
	float body = 0.37 - length(p) + (curl - 0.5) * 0.32 - (1.0 - clamp(custom.y * 1.4, 0.0, 1.0)) * 0.35;
	// Soft where it meets the floor and the bodies in it.
	float depth = texture(depth_texture, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float soft = clamp((VERTEX.z - behind.z / behind.w) / 0.5, 0.0, 1.0);
	float near = smoothstep(3.0, 6.5, -VERTEX.z);
	vec3 color = mix(dark * 0.7, mix(dark, edge, 0.6), hard(0.03, body - p.y * 0.3 + (curl - 0.5) * 0.3 - 0.06));
	color = mix(color, light, hard(0.62, curl) * step(0.1, custom.z) * custom.z);
	float alpha = clamp(hard(0.0, body) * soft * near * opacity, 0.0, 0.92);
	vec4 done = vec4(color * alpha, alpha);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
