// How every Water attack is painted, after the pictures in art_source/water:frost/:
// flat blues with hard borders, a bright cyan heart, deep blue crescents, and thick
// pale foam with torn points along every edge.
//
//   water_paint()   for a shape that knows how far its border is
//   water_small()   for a loose drop
//
// `dark` goes from 0, clear water, to 1: the black water of the whip.

#include "res://shaders/paint.gdshaderinc"

const float WATER_SHINE = 1.12;

vec3 water_violet(float dark) { return mix(vec3(0.060, 0.045, 0.66), vec3(0.0012, 0.0008, 0.010), dark); }
vec3 water_deep(float dark) { return mix(vec3(0.002, 0.032, 0.56), vec3(0.0010, 0.0014, 0.014), dark); }
vec3 water_blue(float dark) { return mix(vec3(0.008, 0.170, 0.90), vec3(0.0030, 0.0070, 0.050), dark); }
vec3 water_cyan(float dark) { return mix(vec3(0.014, 0.540, 0.96), vec3(0.0080, 0.0320, 0.160), dark); }
vec3 water_pale(float dark) { return mix(vec3(0.300, 0.720, 0.98), vec3(0.0450, 0.1400, 0.420), dark); }
vec3 water_foam(float dark) { return mix(vec3(0.740, 0.930, 1.00), vec3(0.3200, 0.5600, 0.880), dark); }

// edge   0 at the border, 1 in the middle of the piece
// flow   along the stream and across it
// foam   how wide the foam along the border is, in the unit of `edge`
vec3 water_paint(float edge, vec2 flow, float foam, float dark) {
	float shapes = paint_noise(flow * vec2(1.3, 4.0)) * 0.7 + paint_noise(flow * vec2(3.4, 11.0) + 5.0) * 0.3;
	vec3 tone = mix(water_blue(dark), water_deep(dark), hard(0.56, shapes));
	tone = mix(tone, water_cyan(dark), hard(0.60, 1.0 - shapes));
	float wide = foam * mix(0.45, 1.6, paint_noise(vec2(flow.x * 2.6, 3.0)));
	tone = mix(water_pale(dark), tone, hard(wide * 1.5, edge));
	return mix(water_foam(dark) * WATER_SHINE, tone, hard(wide, edge));
}

// Something round but small: a light rim, a blue middle and a point of light.
vec3 water_small(vec3 normal, vec3 view, float own, float dark) {
	float facing = clamp(dot(normal, view), 0.0, 1.0);
	vec3 tone = mix(water_blue(dark), water_cyan(dark), step(0.5, own));
	tone = mix(water_foam(dark), tone, hard(0.55, facing));
	float window = hard(0.0, 0.2 - length(normal.xy - vec2(-0.25, 0.4)));
	return mix(tone, water_foam(dark) * WATER_SHINE, window);
}

// One pointed flick after another along a border. It grows slowly and ends sharply, so
// it looks as if it is torn off backward. Gives 0 to 1. `at` counts the flicks.
float water_flick(float at, float seed) {
	float own = paint_hash(vec2(floor(at), seed));
	float along = fract(at);
	return (0.25 + 0.75 * own) * pow(along, 1.7);
}
