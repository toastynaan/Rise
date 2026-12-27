// The hanging branches of a tree. They sway, are darker near the trunk, and
// every tree has its own shade. Branches right in front of the camera fade,
// so they never hide the fight. Used by ForestLook.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 deep_color : source_color = vec3(0.05, 0.105, 0.085);
// Fully gone at the first distance from the camera, whole at the second.
uniform vec2 fade_range = vec2(3.5, 8.5);
uniform vec3 tip_color : source_color = vec3(0.17, 0.33, 0.17);

varying float outward;
varying float shade;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	outward = clamp(length(VERTEX.xz) / 2.7, 0.0, 1.0);
	shade = fract(sin(dot(foot.xz, vec2(12.9, 78.2))) * 4375.5);
	float wind = sin(TIME * 0.9 + foot.x * 0.11 + foot.z * 0.07) + 0.5 * sin(TIME * 2.3 + foot.x + VERTEX.y);
	VERTEX.xz += vec2(0.06, 0.04) * wind * outward * (VERTEX.y * 0.12);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	if (!IN_SHADOW_PASS && smoothstep(fade_range.x, fade_range.y, length(VERTEX)) < hash(floor(FRAGCOORD.xy)) + 0.01) {
		discard;
	}
	vec3 color = mix(deep_color, tip_color, outward * outward);
	ALBEDO = color * mix(0.75, 1.3, shade);
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	BACKLIGHT = tip_color * 0.5;
}
