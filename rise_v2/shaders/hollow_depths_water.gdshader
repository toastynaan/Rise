// The still lake of The Hollow Depths. It mirrors what stands around it: each
// pixel follows its reflected line of sight over the picture until it meets
// something. What it does not meet is the haze, or the light of the way down.
// Set as the shader of WorldHazard's material by HollowDepths.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/flat_noise.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 deep_color : source_color = vec3(0.01, 0.05, 0.07);
uniform vec3 mist_color : source_color = vec3(0.18, 0.55, 0.62);
uniform vec3 high_color : source_color = vec3(0.02, 0.05, 0.08);
uniform vec3 gleam_color : source_color = vec3(0.45, 0.85, 0.88);
uniform float blood : hint_range(0.0, 1.0) = 0.0;
const int STEPS = 16;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 get_view_place(vec2 uv, mat4 unproject) {
	vec4 at = unproject * vec4(uv * 2.0 - 1.0, texture(depths, uv).r, 1.0);
	return at.xyz / at.w;
}

void fragment() {
	// Long, slow waves that only bend the mirror a little.
	float wave = flat_noise(place.xz * vec2(0.5, 1.5) + TIME * vec2(0.10, 0.16)) - 0.5;
	float small = flat_noise(place.xz * vec2(1.6, 4.6) - TIME * vec2(0.12, 0.25)) - 0.5;
	vec3 up = normalize(vec3(0.030 * wave + 0.012 * small, 1.0, 0.050 * wave + 0.022 * small));
	vec3 normal = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	vec3 sight = normalize(VERTEX);
	vec3 way = reflect(sight, normal);
	vec3 in_world = (INV_VIEW_MATRIX * vec4(way, 0.0)).xyz;

	vec3 mirrored = mix(mist_color * 0.75, high_color, smoothstep(0.0, 0.6, in_world.y));
	float went = 0.6;
	float stride = 0.7;
	vec2 uv = SCREEN_UV;
	for (int n = 0; n < STEPS; n++) {
		vec3 at = VERTEX + way * went;
		vec4 clip = PROJECTION_MATRIX * vec4(at, 1.0);
		uv = clip.xy / clip.w * 0.5 + 0.5;
		if (clip.w <= 0.0 || uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
			break;
		}
		float behind = get_view_place(uv, INV_PROJECTION_MATRIX).z - at.z;
		bool is_last = n == STEPS - 1;
		// The last step reaches the far walls.
		if ((behind > 0.0 && behind < stride * 1.6 + 0.6) || is_last) {
			vec2 rim = smoothstep(vec2(0.0), vec2(0.08), uv) * smoothstep(vec2(0.0), vec2(0.08), 1.0 - uv);
			if (!is_last || behind <= 0.0) {
				mirrored = mix(mirrored, texture(screen, uv).rgb, rim.x * rim.y);
			}
			break;
		}
		stride *= 1.38;
		went += stride;
	}

	float facing = clamp(dot(-sight, normal), 0.0, 1.0);
	float share = mix(0.90, 0.34, smoothstep(0.02, 0.75, facing));
	vec3 color = mix(deep_color, mirrored, share);
	// Flat streaks of light, and a thin bright line where the water meets land.
	float streak = flat_noise(place.xz * vec2(0.22, 1.1) + TIME * vec2(0.03, 0.05));
	color += gleam_color * 0.05 * step(0.70, streak);
	vec3 below = (INV_VIEW_MATRIX * vec4(get_view_place(SCREEN_UV, INV_PROJECTION_MATRIX), 1.0)).xyz;
	float shore = 1.0 - step(0.16 + 0.10 * small + 0.05 * sin(TIME * 0.8 + place.x * 0.6 + place.z * 0.4), place.y - below.y);
	color = mix(color, gleam_color * 0.40, shore * step(length(VERTEX), 60.0));
	ALBEDO = mix(color, vec3(0.24, 0.01, 0.015) + color * 0.3, blood * 0.85);
}
