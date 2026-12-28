shader_type spatial;
// A black ball with a violet rim that fades into the air. Used for the Void
// Orb, the Black Moons, the Dead Star and Black Hole.
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.7, 0.3, 1.0);
uniform float rim_power = 2.2;
uniform float glow = 1.0;
uniform float opacity = 1.0;

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// A hole with a burning rim: ink outside, then violet, then nothing.
	float away = 1.0 - facing;
	float flicker = paint_noise(vec2(atan(NORMAL.y, NORMAL.x) * 3.0 + TIME * 2.5, TIME * 1.6)) - 0.5;
	float rim = 1.18 - abs(away - 0.62 + flicker * 0.1) / (0.3 + flicker * 0.12) * (rim_power / 2.2);
	float heat = rim * mix(0.75, 1.0, clamp(glow, 0.0, 1.0)) - (1.0 - opacity) * 0.9;
	vec4 light = paint(heat, vec3(0.012, 0.0, 0.03), tint * 0.32, tint, vec3(1.0, 0.86, 1.0) * 1.2 * glow);
	float hole = hard(0.12, facing) * clamp(opacity * 1.4, 0.0, 1.0);
	vec4 done = mix(vec4(vec3(0.006, 0.0, 0.014) * hole, hole), light, step(0.2, heat));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
