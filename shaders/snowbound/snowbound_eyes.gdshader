// The eyes of the Snowbound: two holes of ink. `open` closes them to a line.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float open : hint_range(0.0, 1.0) = 1.0;
uniform vec3 ink : source_color = vec3(0.030, 0.034, 0.075);

void fragment() {
	// A shut eye is a thin line that hangs a little.
	float middle = 0.5 + (1.0 - open) * (0.06 - 0.35 * (UV.x - 0.5) * (UV.x - 0.5));
	if (abs(UV.y - middle) > 0.5 * max(open, 0.07)) {
		discard;
	}
	ALBEDO = ink;
}
