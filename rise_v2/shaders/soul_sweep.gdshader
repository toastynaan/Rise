// The path of a scythe, on a flat square from -1 to 1: a bright edge that
// runs round and a thin wake that fades behind it. Used by SoulSweep.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.2, 0.72, 0.54);
uniform vec3 pale : source_color = vec3(0.88, 1.0, 0.95);
// How much of the sweep is done, from 0 to 1, and how far round it goes in all.
uniform float progress = 0.0;
uniform float turn = 6.2831853;
uniform float strength = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float reach = length(p);
	// 0 where the sweep starts. It starts to the right and turns to the left.
	float angle = atan(-p.x, -p.y) + turn * 0.5;
	angle = mod(angle, 6.2831853);
	float head = progress * (turn + 1.6);
	float behind = head - angle;
	float is_cut = step(0.0, behind) * step(angle, turn);
	// A crescent of brush strokes: widest just behind the blade.
	float bristle = paint_noise(vec2(reach * 26.0, angle * 0.9)) * 0.6 + paint_noise(vec2(reach * 60.0, angle * 1.7)) * 0.4;
	float width = mix(0.05, 0.46, smoothstep(0.0, 0.25, behind) * exp(-behind * 1.1)) * smoothstep(0.0, 0.7, angle);
	float inward = (0.985 - reach) / max(width, 0.001);
	float heat = min(inward * 8.0, 1.25 - inward * (0.75 + 0.7 * bristle));
	heat = min(heat, 1.3 - behind * 0.42) * is_cut * step(reach, 0.985);
	heat -= (1.0 - strength) * (0.4 + 1.1 * bristle);
	vec4 done = paint(heat, deep * 0.12, deep * 0.6, mix(deep, pale, 0.45), pale * 1.25);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
