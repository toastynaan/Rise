// A rope of running water through a row of points, always turned to the camera but
// shaded round, like a stream in the air. Long strokes run along it, one border is
// foam. Built by BloodStrand, which any school can use for a rope: VERTEX is a point,
// NORMAL the way there, UV.x meters along it, UV.y the side from -1 to 1, UV2.x half
// its width there.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/water/shared/water.gdshaderinc"

uniform float dark : hint_range(0.0, 1.0) = 0.0;
// How fast the water runs along it, in meters a second.
uniform float pace = 5.0;
// Above 0 it tears. At 1 it is gone.
instance uniform float torn = 0.0;

const float ROOM = 1.7;

varying vec3 aside;
varying vec3 ahead;

void vertex() {
	ahead = normalize(CAMERA_POSITION_WORLD - VERTEX);
	vec3 side = cross(normalize(NORMAL), ahead);
	side = length(side) > 0.001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	aside = side;
	VERTEX = (VIEW_MATRIX * vec4(VERTEX + side * UV.y * max(UV2.x, 0.001) * ROOM, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	float moving = UV.x - TIME * pace;
	float wide = max(UV2.x, 0.001);
	// Its borders swell and shrink slowly, each on its own.
	float across = UV.y * ROOM;
	float swell = paint_noise(vec2(moving * 1.5, step(0.0, across) * 9.0));
	float border = 0.74 + 0.50 * swell * swell;
	float round_at = clamp(across / border, -1.0, 1.0);
	float strand = paint_noise(vec2(moving * 0.9, across * 2.2 + 8.0));
	float edge = (border - abs(across)) * 0.5;
	edge = min(edge, (1.05 - torn * 1.3 - strand * (0.15 + torn * 0.7)) * 0.9);
	// Single drops ride along outside it.
	float bead = paint_hash(vec2(floor(moving * 2.2), step(0.0, across)));
	vec2 from_bead = vec2((fract(moving * 2.2) - 0.5) / 2.2 / wide, abs(across) - 1.25 - 0.2 * bead);
	float drops = (0.10 + 0.13 * bead) * (1.0 - torn) - length(from_bead * vec2(0.6, 1.0));
	edge = max(edge, bead > 0.72 ? drops : -1.0);
	float inside = hard(0.0, edge);
	vec3 normal = normalize(aside * round_at + ahead * sqrt(max(1.0 - round_at * round_at, 0.0)));
	float light = dot(normal, WATER_SUN) * 0.5 + 0.5;
	vec3 tone = water_skin(vec2(moving * 0.8, round_at * 0.55), light, 0.37, dark);
	// Foam along the upper border, thick and thin in turn.
	float upper = aside.y < 0.0 ? -round_at : round_at;
	float foam = 0.20 + 0.34 * paint_noise(vec2(moving * 2.3, 3.0));
	tone = mix(tone, water_pale(dark), hard(1.0 - foam * 1.5, upper) * 0.85);
	tone = mix(tone, water_foam(dark) * mix(WATER_SHINE, 1.0, dark), hard(1.0 - foam, upper));
	tone = mix(tone, water_pale(dark), hard(0.93, -upper) * 0.8);
	ALBEDO = tone * inside;
	ALPHA = inside;
	PREMUL_ALPHA_FACTOR = 1.0;
}
