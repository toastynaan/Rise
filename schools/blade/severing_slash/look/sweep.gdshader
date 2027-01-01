// The sweep of Severing Slash: one fat crescent that races round the swordsman.
// A long thin tail swells into a broad belly with a torn hole in it and ends in
// a point, and a loose piece trails behind. Used by sweep_look.gd, on the band of
// arc_mesh.gd. The middle of the arc is along -Z.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/blade/shared/steel.gdshaderinc"

// How far it has come: 1 is all the way round, then it goes until 2. The whole
// arc in radians. A number of its own. The radius in meters.
instance uniform vec4 stroke_now = vec4(1.0, 4.9, 0.0, 3.4);
// 1 is a normal slash. Above it the crescent is broader.
instance uniform float weight = 1.0;

const float OUTSIDE = 1.16;
const float INSIDE = 0.38;
// The broad part lies in front of the swordsman and not beside them. In radians.
// sweep_look.gd has the same number.
const float EARLY = 1.1;

void vertex() {
	float angle = (UV.x - 0.5) * stroke_now.y - EARLY;
	float reach = mix(OUTSIDE, INSIDE, UV.y);
	// Like a shallow dish, so that one sees into the far side of it.
	VERTEX = vec3(sin(angle) * reach, (reach - 0.7) * 0.2, -cos(angle) * reach);
}

void fragment() {
	float seed = stroke_now.z;
	float span = stroke_now.y;
	float head = clamp(stroke_now.x, 0.02, 1.0);
	float gone = clamp(stroke_now.x - 1.0, 0.0, 1.0);
	float x = UV.x / head;
	// How far in from the edge, as a share of the radius.
	float deepness = 1.0 - mix(OUTSIDE, INSIDE, UV.y);
	float bristle = paint_noise(vec2(x * 4.0 + seed - gone * 2.0, deepness * 52.0 + seed * 3.0));
	float torn = paint_noise(vec2(x * 15.0 + seed * 5.0, 1.0)) * 0.65 + paint_noise(vec2(x * 41.0 + seed, 7.0)) * 0.35;

	// The crescent itself.
	float y = clamp((x - 0.13) / 0.87, 0.0, 1.0);
	float belly = pow(y, 2.1) * pow(1.0 - y, 0.55) / 0.255;
	float room = 0.34 * weight * belly * (1.0 - gone * gone * 0.9);
	float inner = room * (0.66 + 0.5 * torn);
	float edge = min(deepness, inner - deepness);
	vec2 hole = vec2((y - 0.77 + (torn - 0.5) * 0.05) / 0.12, (deepness / max(room, 0.001) - 0.68) / (0.13 + 0.1 * gone));
	edge = min(edge, (length(hole) - 1.0) * room * 0.16);
	// It goes from its tail on, in strands.
	edge = min(edge, (y - gone * 1.15 + 0.02 - 0.16 * bristle * step(0.001, gone)) * span * 0.5);

	// The loose piece at its end.
	float piece = x / 0.115;
	float lens = 0.3 * weight * 0.2 * 4.0 * piece * (1.0 - piece) * (1.0 - gone * 1.8);
	float loose = min(deepness - 0.03, lens * (0.75 + 0.5 * torn) + 0.03 - deepness);
	edge = max(edge, mix(loose, -1.0, step(1.0, piece)));

	// Thin lines of moved air run along inside of it.
	float line_at = room * 1.25 + 0.05;
	float line = 0.007 * smoothstep(0.35, 0.8, y) - gone * 0.02 - abs(deepness - line_at);
	edge = max(edge, line);

	edge = mix(edge, -1.0, step(1.0, x));
	edge *= stroke_now.w;
	float white = hard(0.0, (inner * 0.42 - deepness) * stroke_now.w);
	white = max(white, 1.0 - smoothstep(0.0, 0.12, abs(stroke_now.x - 1.0)));
	white = max(white, hard(0.0, line));
	float grain = step(0.66, bristle) * 0.5 + step(0.85, deepness / max(inner, 0.001)) * 0.5;
	float halo = 0.5 * (1.0 - gone) * smoothstep(0.1, 0.6, y) * (1.0 - step(1.0, x));
	vec4 done = steel(edge, white, grain, halo);
	// The band ends, and the light with it.
	float rim = smoothstep(0.0, 0.05, UV.y) * smoothstep(0.0, 0.05, UV.x);
	ALBEDO = done.rgb * mix(rim, 1.0, done.a);
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
