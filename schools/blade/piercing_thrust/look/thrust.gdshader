// The stab of Piercing Thrust: a slim needle of light that shoots on from the point
// of the sword, and a few streaks of torn air behind it. It always turns its broad side to the
// camera. The node points along -Z. Used by thrust_look.gd, on the band of
// arc_mesh.gd: UV.x runs from the hand to the point.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://schools/blade/shared/steel.gdshaderinc"

// How far it has come: 1 is at full length, then it goes until 2. Its length and
// half its width in meters. A number of its own.
instance uniform vec4 stroke_now = vec4(1.0, 6.0, 0.5, 0.0);

// The needle is drawn this far in front of whoever it goes through, in meters.
// Otherwise the first enemy in its line would hide it.
const float PULL = 2.2;

void vertex() {
	vec3 onward = -normalize(MODEL_MATRIX[2].xyz);
	vec3 place = MODEL_MATRIX[3].xyz + onward * UV.x * stroke_now.y;
	vec3 side = normalize(cross(onward, CAMERA_POSITION_WORLD - place) + vec3(0.00001));
	place += side * (UV.y * 2.0 - 1.0) * stroke_now.z * 1.6;
	VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
	// Nearer to the camera, at the same place on the screen.
	VERTEX *= 1.0 - min(PULL * smoothstep(0.04, 0.3, UV.x) / length(VERTEX), 0.5);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float seed = stroke_now.w;
	float head = clamp(stroke_now.x, 0.05, 1.0);
	float gone = clamp(stroke_now.x - 1.0, 0.0, 1.0);
	float x = UV.x / head;
	float y = abs(UV.y * 2.0 - 1.0) * 1.6;
	float side = step(0.5, UV.y);
	// It begins at the point of the sword, and is broadest at two thirds of the way.
	float room = pow(clamp(x, 0.0, 1.0), 1.5) * pow(clamp(1.0 - x, 0.0, 1.0), 0.62) / 0.285;
	room *= smoothstep(0.36, 0.66, x);
	float needle = (room * 0.3 * (1.0 - gone * 0.85) - y) * stroke_now.z;

	// Where it has no width yet, there is no line either.
	needle -= (1.0 - smoothstep(0.0, 0.12, room)) * 0.15;

	// Streaks of air to both sides, further out the further back.
	float lane = y * 9.0 + side * 17.0 + seed * 5.0;
	float cell = floor(lane);
	float luck = paint_hash(vec2(cell, floor(seed * 10.0)));
	float from = 0.26 + luck * 0.3 + gone * 0.5;
	float until = 0.62 + 0.34 * paint_hash(vec2(cell, 4.0)) - y * 0.28;
	float along = clamp((x - from) / max(until - from, 0.01), 0.0, 1.0);
	float streak = (along * (1.0 - along) * 4.0 * 0.34 - abs(fract(lane) - 0.5) - gone * 0.3) / 9.0 * 1.0;
	streak = mix(-1.0, streak * stroke_now.z, step(0.6, paint_hash(vec2(cell, 9.0 + floor(seed * 10.0)))) * step(0.02, along) * step(along, 0.98));

	float edge = max(needle, streak);
	edge = min(edge, (x - gone * 1.05) * stroke_now.y * 0.35);
	edge = mix(edge, -1.0, step(1.0, x));
	float white = max(hard(0.0, needle - room * 0.1 * stroke_now.z), step(0.0, streak));
	float halo = 0.6 * (1.0 - gone) * smoothstep(0.15, 0.6, x) * smoothstep(1.0, 0.86, x);
	vec4 done = steel(edge, white, 0.0, halo);
	float rim = smoothstep(1.6, 1.1, y);
	ALBEDO = done.rgb * mix(rim, 1.0, done.a);
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
