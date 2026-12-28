// One puff of steam on a card that turns to the camera. A streak points the
// way it flies instead. Used by SteamPuffs.
// INSTANCE_CUSTOM  x = seed, y = age from 0 to 1, z = how thick it is,
//                  w = 1 for a streak
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 thin_color : source_color = vec3(0.5, 0.62, 0.72);
uniform vec3 thick_color : source_color = vec3(0.86, 0.93, 0.97);
uniform float opacity = 0.36;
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
	float tall = length(MODEL_MATRIX[1].xyz);
	vec3 view = normalize(INV_VIEW_MATRIX[3].xyz - origin);
	vec3 up = normalize(INV_VIEW_MATRIX[1].xyz);
	if (custom.w > 0.5) {
		up = normalize(MODEL_MATRIX[1].xyz);
	}
	vec3 side = normalize(cross(up, view) + vec3(0.0001));
	vec3 world = origin + side * VERTEX.x * wide + up * VERTEX.y * tall;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV - 0.5;
	float seed = custom.x * 40.0;
	float turn = seed + custom.y * (custom.x - 0.5) * 2.0;
	vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	if (custom.w > 0.5) {
		q = vec2(p.x, p.y * 0.8 + custom.y * 2.0);
	}
	float curl = noise(q * 4.0 + seed) * 0.6 + noise(q * 9.0 - seed + custom.y * 1.5) * 0.4;
	// It billows, then holes open in it until it is gone.
	float body = 0.36 - length(p) + (curl - 0.5) * 0.3 - custom.y * custom.y * (0.1 + 0.5 * curl);
	body -= (1.0 - smoothstep(0.0, 0.12, custom.y)) * 0.3;
	float cover = hard(0.0, body);
	float lit = hard(0.05, body + p.y * -0.25 + (curl - 0.5) * 0.25);
	// Soft where it meets the floor and the bodies in it.
	float depth = texture(depth_texture, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float soft = clamp((VERTEX.z - behind.z / behind.w) / 0.5, 0.0, 1.0);
	float near = smoothstep(2.5, 6.5, -VERTEX.z);
	float alpha = clamp(cover * soft * near * custom.z * opacity * (1.9 + custom.w), 0.0, 0.85);
	float glint = hard(0.17, body + p.y * -0.3 + (curl - 0.5) * 0.2);
	vec3 color = mix(thin_color * 0.8, thick_color, lit);
	vec4 done = vec4(mix(color, vec3(1.12), glint) * alpha, alpha);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
