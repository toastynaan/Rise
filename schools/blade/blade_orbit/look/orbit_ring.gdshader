// The ring of liquid steel that a circling blade draws round the swordsman. It is
// white-hot and torn right behind the blade, then silver, and turns into dark
// glass with bright flecks where it is oldest. Used by orbit_blade.gd, on the
// band of arc_mesh.gd. The blade is at +X and the ring lies behind it. Meters in
// Y, and a radius of 1 in X and Z.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/blade/shared/steel.gdshaderinc"

// How much of the circle it is, in radians. The radius in meters. Where the blade
// is now, in radians, so that what it has drawn stays where it is. A number of
// its own.
instance uniform vec4 ring_now = vec4(5.0, 2.2, 0.0, 0.0);

const float HALF_WIDTH = 0.17;

void vertex() {
	float angle = -UV.x * ring_now.x;
	// The upper half of a tube, so that it has an inside and an outside.
	float around = UV.y * PI;
	float broad = mix(1.0, 0.45, UV.x) * smoothstep(-0.02, 0.2, UV.x) * HALF_WIDTH * 1.5;
	float reach = 1.0 + cos(around) * broad;
	VERTEX = vec3(cos(angle) * reach, sin(around) * 0.16 - 0.06, sin(angle) * reach);
}

void fragment() {
	float age = UV.x;
	float across = UV.y * 2.0 - 1.0;
	float drawn = (ring_now.z - age * ring_now.x) * ring_now.y;
	float seed = ring_now.w * 9.0;
	// Long streaks, as of something liquid that is flung round.
	float flow = paint_noise(vec2(drawn * 0.42 + seed, across * 2.6 + drawn * 0.22)) * 0.55 + paint_noise(vec2(drawn * 0.9 + seed * 3.0, across * 7.0 - drawn * 0.3)) * 0.45;
	float torn = paint_noise(vec2(drawn * 1.3 + seed * 2.0, step(0.0, across) * 9.0)) * 0.55 + paint_noise(vec2(drawn * 4.2, step(0.0, across) * 5.0 + seed)) * 0.45;

	float meters = HALF_WIDTH * ring_now.y * mix(1.0, 0.45, age);
	float room = mix(0.45, 1.05, torn) * smoothstep(0.0, 0.1, age) * pow(1.0 - age, 0.3);
	float edge = (room - abs(across)) * meters;
	float heat = 1.0 - age * 1.55 + (flow - 0.5) * 1.25;
	// Holes torn into it, as in moving water.
	edge = min(edge, (0.25 + heat * 0.25 - smoothstep(0.68, 0.8, flow) * step(0.2, age) * 0.6) * meters);

	float hot = hard(0.62, heat);
	float silver = hard(0.3, heat);
	float shade = hard(0.02, heat);
	// Dark glass keeps a white rim and throws bright flecks.
	float rim = step(edge, 0.022) * step(0.0, edge);
	float fleck = hard(0.8, paint_noise(vec2(drawn * 2.6 + seed, across * 6.0)) + 0.12 * flow) * (1.0 - silver);
	vec4 done = steel(edge, max(hot, max(fleck, rim * step(0.35, torn))), 1.0 - silver, 0.55 * (1.0 - age));
	float glass = (1.0 - shade) * (1.0 - max(fleck, rim)) * done.a;
	done.rgb = mix(done.rgb, ink * 1.3 * 0.72, glass);
	done.a = mix(done.a, 0.72, glass);
	ALBEDO = done.rgb * mix(smoothstep(1.0, 0.8, abs(across)), 1.0, done.a);
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
