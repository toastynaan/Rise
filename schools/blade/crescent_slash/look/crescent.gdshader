// The upright crescent of Crescent Slash. It begins as one bright point high
// above, comes down in an arc, and breaks up into many strands where it drives
// into the ground. Used by crescent_look.gd, on the band of arc_mesh.gd. It
// stands in the plane of X (ahead) and Y (up), and its radius is 1.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/blade/shared/steel.gdshaderinc"

// How far it has come: 1 is in the ground, then it goes until 2. Where it
// begins and where it ends, in radians over level. A number of its own.
instance uniform vec4 stroke_now = vec4(1.0, 1.9, -0.36, 0.0);
// Its radius in meters, and how broad it is. 1 is normal.
instance uniform vec2 size = vec2(3.0, 1.0);

const float OUTSIDE = 1.1;
const float INSIDE = 0.42;

void vertex() {
	float angle = mix(stroke_now.y, stroke_now.z, UV.x);
	float reach = mix(OUTSIDE, INSIDE, UV.y);
	VERTEX = vec3(cos(angle) * reach, sin(angle) * reach, 0.0);
}

void fragment() {
	float seed = stroke_now.w;
	float head = clamp(stroke_now.x, 0.02, 1.0);
	float gone = clamp(stroke_now.x - 1.0, 0.0, 1.0);
	// 0 high above, 1 in the ground.
	float x = UV.x;
	float deepness = 1.0 - mix(OUTSIDE, INSIDE, UV.y);
	float drawn = head - x;

	// The edge of the blade: a hair at the top, broad in the ground.
	float room = 0.105 * size.y * pow(x, 0.95) * (1.0 - gone * 0.75) + 0.006;
	float waver = (paint_noise(vec2(x * 11.0 + seed, 3.0)) - 0.5) * 0.02 * x;
	float blade = min(deepness + waver, room - deepness);

	// The strands behind it. Each keeps its own lane, and all of them run together
	// at the top.
	float fan = 0.5 * size.y * pow(x, 1.75) + 0.004;
	float lane = (deepness - room) / fan;
	float pattern = paint_noise(vec2(lane * 11.0 + seed * 7.0, seed)) * 0.72 + paint_noise(vec2(lane * 27.0 + seed * 3.0, seed + 5.0)) * 0.28;
	float flow = paint_noise(vec2(lane * 14.0 + seed, x * 4.0 - TIME * 3.0)) * 0.22;
	float thin = pattern + flow - 0.5 - lane * 0.3 - (1.0 - x) * 0.25 - gone * 0.75;
	float strand = thin * fan * 0.16;
	strand = mix(strand, -1.0, step(lane, 0.0) + step(1.0, lane));

	float edge = max(blade, strand);
	// While it comes down its edge runs ahead, so that it has a point.
	edge = min(edge, (drawn - deepness * 0.9) * 1.1 + smoothstep(0.9, 1.0, head) * deepness);
	// It goes from the top on.
	float bristle = paint_noise(vec2(x * 5.0 + seed, deepness * 48.0));
	edge = min(edge, (x - gone * 1.1 + 0.03 - 0.2 * bristle * step(0.001, gone)) * 1.5);
	edge *= size.x;

	float white = step(0.0, blade) * hard(0.0, (room * 0.72 - deepness) * size.x);
	white = max(white, step(0.13, thin) * step(0.0, lane));
	white = max(white, 1.0 - smoothstep(0.0, 0.1, abs(stroke_now.x - 1.0)));
	float grain = step(0.0, lane) * step(0.55, lane + bristle * 0.3);
	float halo = 0.65 * (1.0 - gone) * smoothstep(0.0, 0.5, x) * step(0.0, drawn);
	vec4 done = steel(edge, white, grain, halo);
	float rim = smoothstep(0.0, 0.06, UV.y) * smoothstep(0.0, 0.1, 1.0 - UV.y);
	ALBEDO = done.rgb * mix(rim, 1.0, done.a);
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
