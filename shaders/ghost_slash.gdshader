// A cut made of violet light: a thin white-hot line with a soft edge that
// races from one end to the other and thins out behind. Used by
// GhostSlashes. UV.y runs along the cut, UV.x across it.
//
// Per cut: INSTANCE_CUSTOM x = how far the head has come (0 to 1),
//          y = how much is left of it (1 to 0),
//          z = how thick the line is, as a share of the ribbon.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 core_color : source_color = vec3(0.95, 0.88, 1.0);
uniform vec3 glow_color : source_color = vec3(0.45, 0.16, 0.95);

varying vec3 state;

void vertex() {
	state = INSTANCE_CUSTOM.xyz;
}

void fragment() {
	float along = UV.y;
	float across = abs(UV.x - 0.5) * 2.0;
	// A point at both ends, fattest near the head.
	float taper = pow(clamp(sin(along * PI), 0.0, 1.0), 0.6);
	float width = (state.z * 2.4 + 0.06) * taper * state.y + 0.001;
	float bristle = paint_noise(vec2(UV.x * 30.0, along * 3.0));
	float heat = (1.0 - across / width) * 1.35 - (1.0 - state.y) * bristle * 0.7;
	heat *= step(along, state.x);
	vec4 done = paint(heat, glow_color * 0.1, glow_color * 0.5, glow_color, core_color * 1.3);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
