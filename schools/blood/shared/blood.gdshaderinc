// How every Blood attack is painted: living blood. Glossy red with black shapes
// stretched along its flow, a hot red band that follows the border, hard white
// reflections and a thin dark outline, so that it reads on sunny grass as well
// as in the dark. Never pink: pink means danger.
//
//   blood_flat()   for a flat shape that knows how far its border is
//   blood_body()   for something round
//   blood_small()  for a loose drop or a thin string
//   crystal()      for blood that has gone hard

#include "res://shaders/paint.gdshaderinc"

const vec3 BLOOD_INK = vec3(0.010, 0.0, 0.0015);
const vec3 BLOOD_DARK = vec3(0.085, 0.0, 0.004);
const vec3 BLOOD_RED = vec3(0.40, 0.0015, 0.008);
const vec3 BLOOD_HOT = vec3(1.0, 0.012, 0.012);
const vec3 BLOOD_WHITE = vec3(1.0, 0.80, 0.74);
// Above 1 the hot band and the reflections bloom a little.
const float BLOOD_SHINE = 1.45;
const float BLOOD_OUTLINE = 0.022;
const float BLOOD_HALO = 0.13;

// 1 in the black shapes that lie in the blood. `flow` is meters along the
// stream and meters across it.
float blood_shapes(vec2 flow) {
	float big = paint_noise(flow * vec2(1.5, 7.5));
	float small = paint_noise(flow * vec2(3.6, 17.0) + 7.0);
	return big * 0.7 + small * 0.3;
}

// edge   meters to the border: above 0 inside the shape, below 0 outside
// flow   meters along the stream and across it, for the shapes in it
// band   meters from the border to the middle of the hot band
// white  1 where light is reflected
// halo   how strong the light around it is
// Render with blend_premul_alpha:
//   ALBEDO = done.rgb; ALPHA = done.a; PREMUL_ALPHA_FACTOR = 1.0;
vec4 blood_flat(float edge, vec2 flow, float band, float white, float halo) {
	float inside = hard(0.0, edge);
	float lined = hard(-BLOOD_OUTLINE, edge);
	float shapes = blood_shapes(flow);
	vec3 tone = mix(BLOOD_RED, BLOOD_DARK, hard(0.53, shapes));
	tone = mix(tone, BLOOD_INK, hard(0.68, shapes));
	// The hot band jumps to another line here and there, like light on a wave.
	float jump = step(0.56, paint_noise(vec2(flow.x * 1.9, 3.0)));
	float middle = band * mix(1.0, 1.9, jump);
	float wide = band * mix(0.62, 0.34, paint_noise(vec2(flow.x * 4.0, 11.0)));
	tone = mix(tone, BLOOD_HOT * BLOOD_SHINE, hard(0.0, wide - abs(edge - middle)));
	tone = mix(tone, BLOOD_WHITE * BLOOD_SHINE, clamp(white, 0.0, 1.0));
	tone = mix(BLOOD_INK, tone, inside);
	float cover = lined * mix(0.82, 1.0, inside);
	vec3 light = BLOOD_HOT * 0.55 * halo * exp(min(edge, 0.0) / BLOOD_HALO) * (1.0 - cover);
	return vec4(tone * cover + light, cover);
}

// The bright window that a wet round thing reflects. `facing` is its normal as
// the camera sees it.
float blood_window(vec3 facing, float size) {
	vec2 at = turned(0.35) * (facing.xy - vec2(-0.30, 0.44));
	return hard(0.0, size * 0.5 - max(abs(at.x) * 1.5, abs(at.y)));
}

// normal, view  as in fragment()
// flow          meters along the body and around it
vec3 blood_body(vec3 normal, vec3 view, vec2 flow, vec3 dark, vec3 red, vec3 hot, float shine) {
	float facing = clamp(dot(normal, view), 0.0, 1.0);
	float shapes = blood_shapes(flow);
	vec3 tone = mix(red, dark, hard(0.53, shapes));
	tone = mix(tone, dark * 0.12, hard(0.68, shapes));
	// The hot band lies along the side that turns away, the outline beyond it.
	float side = facing + (paint_noise(flow * vec2(5.0, 9.0) + 3.0) - 0.5) * 0.16;
	tone = mix(tone, hot * shine, hard(0.36, side) * (1.0 - hard(0.52, side)) * step(-0.35, normal.y));
	tone = mix(dark * 0.12, tone, hard(0.27, facing));
	return mix(tone, BLOOD_WHITE * shine, blood_window(normal, 0.30));
}

// Something round but small, such as a loose drop: two reds, a thin dark side and a
// point of light. Black shapes would swallow it.
vec3 blood_small(vec3 normal, vec3 view, float shade) {
	float facing = clamp(dot(normal, view), 0.0, 1.0);
	float lit = facing * 0.5 + normal.y * 0.4 + shade * 0.25;
	vec3 tone = mix(BLOOD_DARK * 1.6, BLOOD_RED * 1.25, hard(0.22, lit));
	tone = mix(tone, BLOOD_HOT, hard(0.62, lit));
	return mix(tone, BLOOD_WHITE * BLOOD_SHINE, blood_window(normal, 0.42));
}

// Hard blood: dark red glass with white-hot edges.
// line   how close to an edge this is: 1 on the edge, 0 far from it
// facet  a number of its own for each face, from 0 to 1
// flow   meters along it and across it
vec3 crystal(float line, float facet, vec2 flow, float facing, float heat) {
	float veins = paint_noise(flow * vec2(2.2, 13.0) + facet * 31.0) * 0.65 + paint_noise(flow * vec2(6.0, 30.0) + facet * 11.0) * 0.35;
	float lit = facet * 0.5 + veins * 0.55 + facing * 0.12;
	vec3 tone = mix(BLOOD_INK, BLOOD_DARK * 1.3, hard(0.36, lit));
	tone = mix(tone, BLOOD_RED, hard(0.50, lit));
	tone = mix(tone, BLOOD_HOT, hard(0.80, lit));
	tone = mix(tone, BLOOD_HOT * BLOOD_SHINE, hard(0.55, line + (veins - 0.5) * 0.35));
	return mix(tone, BLOOD_WHITE * BLOOD_SHINE, hard(0.80, line)) * mix(1.0, 1.35, heat);
}
