// A sheet of water that is thrown out and up, like the crown of a splash: narrow at its
// foot, wide open at its lip, with round fingers and foam along it. It falls again and
// tears from its foot upward. See water_sheet.gd. Made for a grid: UV.x goes around,
// UV.y from the foot to the lip.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled, fog_disabled;

#include "res://schools/water/shared/water.gdshaderinc"
#include "res://schools/water/shared/water_clear.gdshaderinc"

// Radius of its foot, how far out its lip flies, its height, and a number of its own.
instance uniform vec4 shape = vec4(0.3, 1.2, 1.2, 0.0);
// 0 as it is thrown, 1 when it is gone.
instance uniform float life = 0.0;
instance uniform float dark = 0.0;

varying float tall;
varying vec2 meters;
varying float turn;

// How high the lip stands at an angle, as a share of the height.
float get_lip(float angle) {
	vec2 ring = vec2(cos(angle), sin(angle));
	return 0.50 + 0.55 * paint_noise(ring * 1.6 + shape.w * 31.0) + 0.45 * (paint_noise(ring * 4.3 + shape.w * 57.0) - 0.4);
}

vec3 get_place(float angle, float up) {
	float grown = 1.0 - pow(1.0 - min(life / 0.45, 1.0), 3.0);
	float lip = shape.z * get_lip(angle);
	float foot = 0.16 * grown;
	float out_by = shape.x + shape.y * (foot + (0.8 - foot) * grown * mix(up, up * up, 0.55) + 0.2 * life);
	float high = lip * up * grown * (1.3 - 0.3 * up) - shape.z * 0.85 * life * life * up;
	// The lip turns over as it falls.
	high -= lip * 0.20 * pow(up, 6.0) * (0.4 + life);
	return vec3(sin(angle) * out_by, max(high, 0.0) + 0.02, -cos(angle) * out_by);
}

void vertex() {
	turn = (UV.x * 2.0 - 1.0) * PI;
	tall = shape.z * get_lip(turn);
	vec3 place = get_place(turn, UV.y);
	vec3 along = get_place(turn + 0.04, UV.y) - get_place(turn - 0.04, UV.y);
	vec3 upward = get_place(turn, UV.y + 0.03) - get_place(turn, UV.y - 0.03);
	NORMAL = normalize(cross(upward, along) + vec3(0.0, 0.0001, 0.0));
	// Mirrored, or its two ends would not meet.
	meters = vec2(UV.y * (tall + shape.y * 0.5), abs(turn) * (shape.x + shape.y * 0.6));
	VERTEX = place;
	POSITION = water_position((MODEL_MATRIX * vec4(place, 1.0)).xyz, VIEW_MATRIX, PROJECTION_MATRIX);
}

void fragment() {
	vec3 normal = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	// Its lip runs in soft tongues, wide ones and small ones. A whole number of them
	// fits around a crown.
	float round_by = shape.x + shape.y * 0.7;
	vec2 ring = vec2(cos(turn), sin(turn)) * round_by;
	float uneven = paint_noise(ring * 1.4 + shape.w * 40.0);
	float tongues = max(floor(round_by * TAU / 0.62), 4.0);
	float tongue = 0.5 + 0.5 * sin(turn * tongues + uneven * 5.0 + shape.w * 50.0);
	float small = 0.5 + 0.5 * sin(turn * tongues * 2.0 - uneven * 7.0);
	float limit = 1.0 - (0.14 + 0.38 * uneven) * (1.0 - tongue) - 0.09 * small;
	float edge = (limit - UV.y) * (tall + shape.y * 0.4);
	// It tears from its foot upward, along the strokes.
	float torn = smoothstep(0.42, 1.0, life);
	float strand = paint_noise(vec2(meters.y * 4.5 + shape.w * 20.0, meters.x * 0.9));
	edge = min(edge, (UV.y + 0.06 - torn * (0.75 + 0.5 * strand)) * 1.4 + 0.5 * (1.0 - step(0.01, torn)));
	edge = min(edge, (1.12 - torn * 0.9 - strand * (0.35 + torn * 0.5)) * 0.7);
	vec3 foamed = water_foamed(edge, mix(0.15, 0.20, torn) * clamp(shape.z, 0.35, 1.1), meters.yx + vec2(0.0, -life * 0.8));
	if (foamed.x < 0.0) {
		discard;
	}
	float light = water_lit(normal, INV_VIEW_MATRIX) * 0.55 + UV.y * 0.38 - 0.10;
	// The strokes sway as they run out.
	float sway = 0.32 * sin(UV.y * 3.2 + shape.w * 9.0 + uneven * 4.0);
	vec3 tone = water_skin(vec2(meters.x - life * 1.6, meters.y * 1.1 + sway), light * (FRONT_FACING ? 1.0 : 0.9), shape.w, dark);
	float rim = pow(1.0 - clamp(dot(normal, VIEW), 0.0, 1.0), 3.0);
	tone = mix(tone, water_pale(dark), rim * 0.25);
	tone = water_clear(tone, normal, SCREEN_UV, 0.26 * (1.0 - UV.y * 0.6), dark);
	tone += water_foam(dark) * hard(0.5, water_gloss(normal, VIEW, VIEW_MATRIX)) * 0.9;
	// It is white where it leaves the ground.
	foamed.y = max(foamed.y, hard(0.0, 0.05 + 0.07 * strand - UV.y));
	ALBEDO = water_add_foam(tone, foamed, water_lit(normal, INV_VIEW_MATRIX), dark);
}
