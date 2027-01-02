// A flying line of liquid blood with a small arc, sharp at both ends. A hot band runs
// along its edge in front, black shapes lie in it, and its back drips away into drops
// that stay behind. On a
// flat square from -1 to 1 whose -Z is the way it flies. See scythe_shot.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/blood/shared/blood.gdshaderinc"

// Half the width of the square, in meters.
uniform float size = 1.7;
// Seconds it has flown.
uniform float age = 0.0;
uniform float seed = 0.0;
// 0 is whole, 1 is torn into drops and gone.
uniform float torn = 0.0;

// All in halves of its width. How far its two points lie behind its middle, how
// thick it is there, and where on the square its front is.
const float ARC = 0.17;
const float THICK = 0.12;
const float FRONT = -0.3;

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float along = abs(at.x) / 0.97;
	// How far behind its front edge this is.
	float behind = at.y - FRONT - ARC * at.x * at.x;
	float belly = pow(clamp(1.0 - along * along, 0.0, 1.0), 1.1);
	float wave = paint_noise(vec2(at.x * 4.0 + seed, age * 4.0));
	float outside = behind - 0.03 * wave * belly;
	// Drips at its back: narrow, each of another length, longer the longer it flies.
	float comb = paint_noise(vec2(at.x * 8.0 + seed * 3.0, 2.0 + age * 0.8));
	float drips = smoothstep(0.58, 0.86, comb) * (0.04 + 0.10 * min(age * 4.0, 1.0));
	float thick = belly * (THICK + 0.035 * paint_noise(vec2(at.x * 2.5 - age * 3.0, seed)) + drips);
	float inside = thick - behind;
	float edge = min(min(outside, inside), (1.0 - along) * 0.25);
	// Drops that have torn off and fall behind.
	vec2 cell = vec2(at.x * 7.0 + seed, at.y * 5.0 - age * 9.0);
	vec2 own = vec2(paint_hash(floor(cell)), paint_hash(floor(cell) + 7.0));
	vec2 from = (fract(cell) - 0.3 - 0.4 * own) * vec2(1.0, 0.6);
	float drops = (0.1 + 0.12 * own.x) * step(0.66, own.y) - length(from);
	drops = min(drops * 0.22, min(0.1, belly * 0.36 - behind));
	edge = max(edge, mix(-1.0, drops, step(belly * THICK, behind)));
	edge = min(edge, (paint_noise(vec2(at.x * 8.0, at.y * 7.0) + seed) + 0.25 - torn * 1.35) * 0.4);
	edge *= size;
	float white = step(0.7, paint_noise(vec2(at.x * 3.0 - age * 5.0, 21.0 + seed))) * hard(0.0, 0.011 * size - abs(outside * size - 0.045 * size * (1.0 + 0.5 * wave)));
	vec4 done = blood_flat(edge, vec2(at.x * size * 1.2 - age * 2.0, behind * size), 0.022 * size, white * hard(0.02, edge), 0.7 * (1.0 - torn));
	// Near the border of the square the light must be gone.
	vec2 side = smoothstep(vec2(1.0), vec2(0.94), abs(at));
	ALBEDO = done.rgb * mix(side.x * side.y, 1.0, done.a);
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
