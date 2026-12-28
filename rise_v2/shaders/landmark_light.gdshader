// The gold diamond in the great ring: flat planes, each with one tone. The
// mist does not dim it. Used by ForestLandmark.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec3 warm_color : source_color = vec3(0.96, 0.77, 0.40);
uniform float energy = 1.6;

varying float tone;

void vertex() {
	vec3 facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tone = 0.72 + 0.28 * sign(facing.x) * abs(facing.x) + 0.18 * facing.y;
}

void fragment() {
	ALBEDO = warm_color * energy * tone;
}
