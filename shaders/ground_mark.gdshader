// What a heavy blow leaves in the ground, on a flat square from -1 to 1:
// cracks, a scar of a blade, a burn, a stain. Used by GroundMarks.
// COLOR            r = the school, g = 1 for a long scar along -Z
// INSTANCE_CUSTOM  x = when it was made, y = how long it stays, z = seed,
//                  w = its radius in meters
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/paint.gdshaderinc"

// The clock of GroundMarks, in seconds.
uniform float now = 0.0;
uniform vec3 inks[11];
uniform vec3 mids[11];

varying flat vec4 look;
varying flat vec4 state;

void vertex() {
	look = COLOR;
	state = INSTANCE_CUSTOM;
}

// Cracks that run out from the middle, thinner and thinner. 1 in a crack.
float cracks(vec2 p, float seed, float meters) {
	float count = clamp(floor(5.0 + meters * 1.5), 6.0, 13.0);
	float r = length(p);
	float lane = (atan(p.y, p.x) / TAU + 0.5) * count;
	float cell = floor(lane);
	float own = paint_hash(vec2(cell, seed));
	float bend = (paint_noise(vec2(r * meters * 2.2, cell * 5.0 + seed)) - 0.5) * 0.75 * smoothstep(0.0, 0.25, r);
	float aside = abs(fract(lane) - 0.5 + bend) * TAU / count * r * meters;
	float reach = 0.5 + 0.48 * own;
	float width = 0.075 * (1.0 - r / reach) * (0.5 + paint_noise(p * meters * 6.0 + seed));
	float line = 1.0 - aside / max(width, 0.001);
	// A twig on every other one.
	vec2 way = vec2(fract(lane) - 0.5 + bend, r - reach * 0.5) * vec2(TAU / count * r, 1.0) * meters;
	vec2 twig = turned(0.8 * sign(own - 0.5)) * way;
	float side = (1.0 - abs(twig.x) / 0.03) * step(0.0, twig.y) * step(twig.y, 0.7) * step(0.35, own);
	return max(line, side) * step(r, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	if (look.g < 0.5) {
		p = (floor(p * state.w * 32.0) + 0.5) / (state.w * 32.0);
	}
	int school = int(look.r + 0.5);
	float age = clamp((now - state.x) / max(state.y, 0.01), 0.0, 1.0);
	float seconds = now - state.x;
	float r = length(p);
	float heat;
	if (look.g > 0.5) {
		float torn = paint_noise(vec2(p.y * 9.0, state.z)) - 0.5;
		heat = stroke(vec2(p.y, p.x + torn * 0.14), 0.97, 0.5);
	} else {
		heat = cracks(p, state.z, state.w);
		// The middle is broken to bits.
		float bits = paint_noise(p * state.w * 3.0 + state.z);
		heat = max(heat, 0.9 - r / (0.3 * (0.5 + bits)));
	}
	// It opens at once and closes in slowly from its thin ends.
	heat -= smoothstep(0.55, 1.0, age) * 0.95 + (1.0 - smoothstep(0.0, 0.05, seconds)) * smoothstep(0.0, 1.0, r);
	float cover = hard(0.08, heat) * 0.72;
	// A little light of the school glows deep in the crack, and dies down soon.
	float burning = smoothstep(0.45, 1.0, heat) * (1.0 - smoothstep(0.0, 0.5, seconds)) * 0.45;
	vec3 earth = mix(vec3(0.020, 0.014, 0.010), inks[school], 0.25);
	vec4 done = vec4(mix(earth, mids[school], burning) * cover, cover);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
