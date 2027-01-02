// Blood that has gone hard: dark red glass with white-hot edges. For the shapes of
// blood_crystal.gd.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://schools/blood/shared/blood.gdshaderinc"

// How far the light of an edge reaches into a face, in meters.
uniform float edge_width = 0.03;
instance uniform float heat = 0.3;

void fragment() {
	float line = 1.0 - min(min(COLOR.r, COLOR.g), COLOR.b) / edge_width;
	float facing = abs(dot(NORMAL, VIEW));
	ALBEDO = crystal(line, UV2.x, UV - vec2(TIME * 0.4, 0.0), facing, heat);
}
