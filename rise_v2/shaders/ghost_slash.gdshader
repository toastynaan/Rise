// A cut made of violet light: a thin white-hot line with a soft edge that
// races from one end to the other and thins out behind. Used by
// GhostSlashes. UV.y runs along the cut, UV.x across it.
//
// Per cut: INSTANCE_CUSTOM x = how far the head has come (0 to 1),
//          y = how much is left of it (1 to 0),
//          z = how thick the line is, as a share of the ribbon.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 core_color : source_color = vec3(0.95, 0.88, 1.0);
uniform vec3 glow_color : source_color = vec3(0.45, 0.16, 0.95);

varying vec3 state;

void vertex() {
	state = INSTANCE_CUSTOM.xyz;
}

void fragment() {
	float along = UV.y;
	if (along > state.x) {
		discard;
	}
	float across = abs(UV.x - 0.5) * 2.0;
	// A point at both ends.
	float taper = pow(clamp(sin(along * PI), 0.0, 1.0), 0.6);
	float width = state.z * taper * state.y + 0.001;
	float core = 1.0 - smoothstep(width * 0.4, width, across);
	float glow = exp(-across * 4.5) * (1.0 - across) * taper * state.y;
	ALBEDO = glow_color * glow * 0.75 + core_color * core * (0.35 + 0.65 * state.y);
}
