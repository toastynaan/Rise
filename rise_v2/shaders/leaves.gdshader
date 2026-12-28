// The hanging branches of a tree: nearly black planes, so that the mist
// behind them carries the colour. They sway, and every tree has its own
// shade. Branches right in front of the camera fade, so they never hide the
// fight. Used by ForestLook.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

#include "res://shaders/forest_light.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.045, 0.075, 0.11);
uniform vec3 tip_color : source_color = vec3(0.07, 0.17, 0.20);
// Fully gone at the first distance from the camera, whole at the second.
uniform vec2 fade_range = vec2(3.5, 9.0);

varying float outward;
varying float shade;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	outward = clamp(length(VERTEX.xz) / 2.4, 0.0, 1.0);
	shade = fract(sin(dot(foot.xz, vec2(12.9, 78.2))) * 4375.5);
	float wind = sin(TIME * 0.9 + foot.x * 0.11 + foot.z * 0.07) + 0.5 * sin(TIME * 2.3 + foot.x + VERTEX.y);
	VERTEX.xz += vec2(0.06, 0.04) * wind * outward * (VERTEX.y * 0.12);
}

// An even pattern of 4 x 4 pixels. Random dots would look like noise.
float weave(vec2 pixel) {
	ivec2 p = ivec2(pixel) % 4;
	int a = p.x ^ p.y;
	int value = ((a & 1) << 3) | ((p.y & 1) << 2) | (a & 2) | ((p.y & 2) >> 1);
	return (float(value) + 0.5) / 16.0;
}

void fragment() {
	if (!IN_SHADOW_PASS && smoothstep(fade_range.x, fade_range.y, length(VERTEX)) < weave(FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = mix(deep_color, tip_color, step(0.62, outward)) * mix(0.8, 1.25, shade);
	ROUGHNESS = 1.0;
	moon_share = 0.75;
	light_wobble = 0.5;
}
