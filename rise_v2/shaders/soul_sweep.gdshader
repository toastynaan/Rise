// The path of a scythe, on a flat square from -1 to 1: a bright edge that
// runs round and a thin wake that fades behind it. Used by SoulSweep.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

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
	// It fades in where it starts, so that no straight edge is seen there.
	float is_cut = smoothstep(0.0, 0.05, behind) * smoothstep(turn, turn - 0.2, angle) * smoothstep(0.0, 0.8, angle);
	float wake = is_cut * exp(-behind * 1.5);
	float edge = is_cut * exp(-behind * 14.0);
	// A crescent: widest at the rim.
	float inner = mix(0.74, 0.42, exp(-behind * 2.0));
	float blade = smoothstep(inner, 0.93, reach) * smoothstep(1.0, 0.965, reach);
	float rim = smoothstep(0.88, 0.955, reach) * smoothstep(1.0, 0.97, reach);
	ALBEDO = mix(deep, pale, clamp(edge + rim * wake, 0.0, 1.0));
	ALPHA = clamp((blade * wake * 0.45 + rim * wake * 0.8 + edge * blade * 0.9) * strength, 0.0, 1.0);
}
