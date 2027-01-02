// The slash of a BladeSweep: a thin level line that races round the swordsman, with a
// point in front and a long tail that runs out to nothing. Used by sweep_look.gd, on
// the band of arc_mesh.gd. The middle of the arc is along -Z.
//
// It is flat: no belly and no bowl. Its thickness turns to whoever looks at it, as
// with a flying slash, so that it is a clean line from above and from the side.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/blade/shared/steel.gdshaderinc"

// How far it has come: 1 is all the way round, then it goes until 2. The whole arc in
// radians. A number of its own. The radius in meters.
instance uniform vec4 stroke_now = vec4(1.0, 4.9, 0.0, 3.4);
// 1 is a normal slash. Above it the line is thicker.
instance uniform float weight = 1.0;

// Meters to each side of the line that are drawn on. Its light needs the room.
const float REACH = 0.42;
// How thick the line is outside of its middle and inside of it, in meters.
const float OUTER = 0.055;
const float INNER = 0.13;

varying float across;

void vertex() {
	float angle = (UV.x - 0.5) * stroke_now.y;
	vec3 out_way = vec3(sin(angle), 0.0, -cos(angle));
	vec3 here = (MODELVIEW_MATRIX * vec4(out_way, 1.0)).xyz;
	// The way outward, turned flat to the eye. Where the ring runs away from the eye
	// that is to the side, and in front and behind it is down and up.
	vec3 along = normalize((MODELVIEW_MATRIX * vec4(cos(angle), 0.0, sin(angle), 0.0)).xyz);
	vec3 outward = normalize((MODELVIEW_MATRIX * vec4(out_way, 0.0)).xyz);
	vec3 side = cross(along, normalize(here));
	side = normalize(side + vec3(0.00001));
	side *= mix(-1.0, 1.0, step(0.0, dot(side, outward)));
	// It stays a flat ring for the most part, and only leans to the eye.
	side = normalize(mix(outward, side, 0.55));
	across = (0.5 - UV.y) * 2.0 * REACH;
	POSITION = PROJECTION_MATRIX * vec4(here + side * across, 1.0);
}

void fragment() {
	float seed = stroke_now.z;
	float head = clamp(stroke_now.x, 0.02, 1.0);
	float gone = clamp(stroke_now.x - 1.0, 0.0, 1.0);
	// 0 at the end of its tail, 1 at its point.
	float x = clamp(UV.x / head, 0.0, 1.0);
	float meters = stroke_now.y * stroke_now.w;
	float torn = paint_noise(vec2(x * meters * 1.3 + seed, 1.0)) * 0.6 + paint_noise(vec2(x * meters * 4.0 + seed, 5.0)) * 0.4;

	// A long tail, and a short sharp point.
	float thick = pow(x, 0.9) * smoothstep(0.0, 0.1, 1.0 - x) * (1.0 - gone) * weight;
	float edge = min(OUTER * thick - across, across + INNER * thick * (0.7 + 0.5 * torn));
	// One hairline runs along inside of it.
	float hair_thick = 0.014 * smoothstep(0.25, 0.7, x) * smoothstep(0.0, 0.16, 1.0 - x) * (1.0 - gone);
	float hair = hair_thick - abs(across + 0.25 * weight);
	float is_hair = step(edge, hair);
	edge = max(edge, hair - 0.03 * (1.0 - step(0.004, hair_thick)));
	// Where it runs out, its outline runs out too.
	edge -= 0.034 * (1.0 - smoothstep(0.0, 0.25, max(thick, hair_thick * 30.0 * is_hair)));
	// It goes from its tail on.
	edge = min(edge, (x - gone * 1.1) * 0.6 + 0.02);
	edge = mix(edge, -1.0, step(head, UV.x));

	float white = max(hard(0.0, across + 0.03 * thick), is_hair * step(0.0, hair));
	float grain = step(across, -0.08 * thick) * 0.7;
	vec4 done = steel(edge, white, grain, 0.5 * smoothstep(0.1, 0.6, thick) * (1.0 - is_hair));
	float rim = smoothstep(REACH, REACH * 0.6, abs(across)) * smoothstep(0.0, 0.05, UV.x);
	ALBEDO = done.rgb * mix(rim, 1.0, done.a);
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
