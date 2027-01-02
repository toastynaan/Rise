// The dark outline of a SpiritSword: the inside of a slightly larger one. It is
// about as wide on the screen near by as far away.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

#include "res://schools/blade/shared/spirit_steel.gdshaderinc"

uniform vec3 ink : source_color = vec3(0.08, 0.09, 0.11);

varying vec3 rest;

void vertex() {
	rest = VERTEX;
	float size = max(length(MODEL_MATRIX[2].xyz), 0.001);
	float away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += (COLOR.rgb * 2.0 - 1.0) * clamp(away * 0.0012, 0.004, 0.03) / size;
}

void fragment() {
	if (get_presence(rest) < 0.0) {
		discard;
	}
	ALBEDO = ink;
}
