// The eyes of the Kindled: nothing but light, in the colour of his fire.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://schools/fire/shared/flame.gdshaderinc"

uniform float strength = 1.0;

void fragment() {
	ALBEDO = mix(core_color, vec3(1.0), 0.45) * 2.4 * strength;
}
