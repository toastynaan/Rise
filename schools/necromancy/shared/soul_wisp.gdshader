// One pointed spark of soul fire, drawn along its own flight. For the numbers in the
// instance transform see shed_place.gdshaderinc.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/necromancy/shared/soul_fire.gdshaderinc"
#include "res://schools/shared/shed_place.gdshaderinc"

varying vec2 spot;
varying flat float number;
varying flat float share;

void vertex() {
	mat4 piece = MODEL_MATRIX;
	float age = now - INSTANCE_CUSTOM.x;
	number = INSTANCE_CUSTOM.y;
	share = clamp(age / INSTANCE_CUSTOM.z, 0.0, 1.0);
	float alive = step(0.0, age) * step(share, 0.999);
	vec3 here = shed_place(piece, age);
	vec3 before = shed_place(piece, age - 0.045);
	vec3 way = here - before;
	float size = piece[2].x * (1.0 - share * 0.6);
	way = length(way) > 0.002 ? normalize(way) * clamp(length(way), size * 1.6, size * 6.0) : vec3(0.0, size * 1.6, 0.0);
	vec3 side = normalize(cross(way, CAMERA_POSITION_WORLD - here) + vec3(0.0001)) * size;
	spot = VERTEX.xy * 2.0;
	// It darts aside as it dies, as sparks do.
	here += side * (soul_zigzag(age * 6.0 + number * 5.0) - 0.5) * 3.0 * share;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = here + (side * spot.x + way * spot.y) * alive;
}

void fragment() {
	// A kite, longest at its back.
	float room = spot.y > 0.35 ? (1.0 - spot.y) / 0.65 : (spot.y + 1.0) / 1.35;
	float heat = room - abs(spot.x);
	float inside = hard(0.0, heat);
	vec3 tone = mix(SOUL_BLACK, SOUL_GREEN, hard(0.2, heat));
	tone = mix(tone, SOUL_HOT * 1.15, hard(0.5, heat) * step(share, 0.6));
	ALBEDO = tone * inside * soul_light();
	ALPHA = inside;
	PREMUL_ALPHA_FACTOR = 1.0;
}
