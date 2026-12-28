// A column of light: bright in its middle, gone at its edges and its top. Used
// by SealLight.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.82, 0.48);
uniform float strength = 0.55;

void fragment() {
	// Seen from the side, only the way around the column counts.
	float middle = abs(normalize(NORMAL.xz + vec2(0.0001)).y);
	// The side of a cylinder has UV.y from 0 at the top to 0.5.
	float low = clamp(UV.y * 2.0, 0.0, 1.0);
	ALBEDO = color;
	ALPHA = pow(middle, 3.0) * low * strength;
}
