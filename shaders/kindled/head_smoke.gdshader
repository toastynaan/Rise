// The smoke behind the fire of the Kindled: billows with round lobes and an ink
// edge that swell as they rise and shrink away at the top. Dark blue as his cloak, with a
// border of firelight where the fire is near.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/fire/shared/flame.gdshaderinc"
#include "res://shaders/paint.gdshaderinc"
#include "res://shaders/kindled/head_strip.gdshaderinc"

uniform vec3 smoke_color : source_color = vec3(0.155, 0.175, 0.295);
uniform vec3 smoke_light : source_color = vec3(0.235, 0.275, 0.455);
uniform vec3 smoke_ink : source_color = vec3(0.045, 0.045, 0.085);
uniform float climbs = 0.16;
// How far behind the fire it is, in meters.
uniform float behind = 0.16;

const int PUFFS = 18;

varying float near;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = strip_corner(UV, MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD, INV_VIEW_MATRIX[0].xyz, behind);
	near = far_enough(length(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz));
}

// How deep a place is inside one billow: a circle with round lobes on its border.
float billow(vec2 off, float size, float own, float turning) {
	float angle = atan(off.y, off.x) + own * 6.0 + turning;
	float lobes = abs(sin(angle * 2.5)) * 0.20 + abs(sin(angle * 4.0 + 1.0)) * 0.07;
	return size * (0.84 + lobes) - length(off);
}

void fragment() {
	// In half widths, so that a billow is round.
	float ratio = tall / wide;
	vec2 p = vec2(UV.x * 2.0 - 1.0, UV.y * ratio);
	float time = TIME * climbs;
	vec2 drift = texture(flame_noise, p * 0.16 - vec2(0.0, time * 0.6)).rg - 0.5;
	vec2 at = p + drift * 0.16;
	float inside = -1.0;
	float border = 1.0;
	float top_light = 0.0;
	for (int n = 0; n < PUFFS; n++) {
		float own = paint_hash(vec2(float(n), 3.7));
		float other = paint_hash(vec2(float(n), 9.1));
		float age = fract(float(n) / float(PUFFS) + time + own * 0.05);
		// Left, right, and every third one in the middle, behind the fire.
		float side = float(n % 3) - 1.0;
		// Up, and outward in an arc.
		vec2 middle = vec2(side * (0.08 + 0.58 * pow(age, 0.8) * (0.40 + 0.75 * own)), (0.16 + 0.76 * age * (0.55 + 0.45 * other)) * ratio);
		middle.x += 0.05 * sin(TIME * 0.9 + float(n) * 2.0) + (own - 0.5) * 0.16;
		float size = (0.15 + 0.24 * other) * smoothstep(0.0, 0.30, age) * (1.0 - smoothstep(0.58, 1.0, age)) * (0.35 + 0.65 * strength);
		if (size < 0.05) {
			continue;
		}
		vec2 off = at - middle;
		float deep = billow(off, size, own, TIME * 0.25 * (own - 0.5));
		if (deep > 0.0) {
			// The one that is drawn last lies in front.
			border = deep;
			// A crescent of light along its upper border.
			top_light = hard(0.0, length(off + vec2(-0.20, 0.34) * size) - size * 0.98);
		}
		inside = max(inside, deep);
	}
	inside -= smoothstep(0.90, 1.0, abs(p.x)) + smoothstep(0.94, 1.0, UV.y);
	float cover = hard(0.0, inside);
	vec3 tone = mix(smoke_color, smoke_light, top_light);
	// Thin lines where one billow lies on another, and ink all around.
	tone = mix(tone, smoke_ink, max(1.0 - hard(0.015, inside), (1.0 - hard(0.010, border)) * 0.5));
	// The fire shines on what is close to it.
	float lit = smoothstep(0.66, 0.10, length(p * vec2(1.15, 0.62) - vec2(0.0, 0.26 * ratio)));
	tone += warm_color * lit * 0.15 * strength;
	cover *= near * smoothstep(0.0, 0.25, strength);
	ALBEDO = tone * cover;
	ALPHA = cover;
	PREMUL_ALPHA_FACTOR = 1.0;
}
