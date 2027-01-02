// The point of the thunderbolt: white-hot along its middle, electric blue toward its
// edges. The mesh comes from spear_head.gd.
// UV  x = 0 on the ridge, 1 on the edge    y = 0 at the neck, 1 at the tip
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://schools/lightning/shared/electric.gdshaderinc"

void fragment() {
	// The white part reaches the edge toward the tip.
	float edge = smoothstep(mix(0.3, 0.75, UV.y), 1.0, UV.x);
	ALBEDO = mix(ELECTRIC_CORE * 2.2, ELECTRIC_MID * 1.7 + vec3(0.03, 0.1, 0.0), edge);
}
