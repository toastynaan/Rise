// Low mist over the ground of the Eternal Crypt: flat shapes in two tones that
// drift, thicker far away, open around the player. It never covers the fight:
// near the camera it is thin. Used by CryptMist on sheets that follow the
// ground. The red of the vertex colour is how much of it lies there.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/flat_noise.gdshaderinc"

uniform vec3 mist_color : source_color = vec3(0.30, 0.52, 0.36);
uniform vec3 pale_color : source_color = vec3(0.52, 0.72, 0.52);
uniform float strength = 0.5;
uniform vec3 walker = vec3(0.0, -100.0, 0.0);
uniform vec2 drift = vec2(0.35, 0.12);
uniform float own = 0.0;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;

varying vec3 place;
varying float lies;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lies = COLOR.r;
}

float soft_edge(float edge, float value) {
	return smoothstep(edge - 0.05, edge + 0.10, value);
}

void fragment() {
	vec2 at = place.xz + drift * TIME + own * 31.0;
	float slow = flat_noise(at * 0.055) * 0.6 + flat_noise(at * 0.15 + TIME * 0.03) * 0.28 + flat_noise(at * 0.41 - TIME * 0.05) * 0.12;
	float away = length(VERTEX);
	float open = smoothstep(2.0, 6.5, length(place.xz - walker.xz));
	float low = soft_edge(0.62 - 0.20 * lies, slow);
	float high = soft_edge(0.72 - 0.17 * lies, slow);
	// It ends softly where something stands in it.
	float behind = texture(depth_map, SCREEN_UV).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, behind, 1.0);
	float gap = clamp((VERTEX.z - view.z / view.w) * 1.6, 0.0, 1.0);
	float far = mix(0.42, 1.0, smoothstep(8.0, 40.0, away));
	ALBEDO = mix(mist_color, pale_color, high * 0.65);
	ALPHA = (low * 0.6 + high * 0.4) * strength * lies * open * far * gap;
}
