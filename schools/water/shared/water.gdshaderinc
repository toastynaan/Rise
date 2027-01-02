// How all water is painted, after the pictures in art_source/water/. A body of
// water is one smooth shape. It is lit, so it has a light and a shaded side. Long
// strokes follow the stream, thin white threads run between them, and foam in round
// bays lies along its borders.
//
//   water_skin()    the body: light, strokes and threads
//   water_foamed()  the foam along a border, and the border that the foam leaves
//   water_lit()     how much light a place gets
//   water_gloss()   the white glint of the sun
//   water_small()   a loose drop
//
// `dark` goes from 0, clear water, to 1: the black water of the whip.

#include "res://shaders/paint.gdshaderinc"

const float WATER_SHINE = 1.0;
const vec3 WATER_SUN = vec3(-0.404, 0.788, 0.465);

vec3 water_night(float dark) { return mix(vec3(0.005, 0.030, 0.070), vec3(0.0006, 0.0008, 0.006), dark); }
vec3 water_deep(float dark) { return mix(vec3(0.010, 0.065, 0.135), vec3(0.0015, 0.0025, 0.020), dark); }
vec3 water_blue(float dark) { return mix(vec3(0.018, 0.100, 0.165), vec3(0.0022, 0.0040, 0.022), dark); }
vec3 water_aqua(float dark) { return mix(vec3(0.045, 0.175, 0.240), vec3(0.0040, 0.0110, 0.050), dark); }
vec3 water_pale(float dark) { return mix(vec3(0.165, 0.320, 0.375), vec3(0.0160, 0.0450, 0.130), dark); }
vec3 water_foam(float dark) { return mix(vec3(0.560, 0.670, 0.700), vec3(0.2000, 0.4000, 0.700), dark); }

// 0 in the shade, 1 in the sun. `normal` points to the camera's side, in view space.
float water_lit(vec3 normal, mat4 to_world) {
	return dot(normalize((to_world * vec4(normal, 0.0)).xyz), WATER_SUN) * 0.5 + 0.5;
}

float water_gloss(vec3 normal, vec3 view, mat4 to_view) {
	vec3 between = normalize(normalize((to_view * vec4(WATER_SUN, 0.0)).xyz) + view);
	return pow(max(dot(normal, between), 0.0), 150.0);
}

// flow   meters along the stream and across it. Move x with the time
// light  from water_lit()
// own    a number of its own, or all water would have the same strokes
vec3 water_skin(vec2 flow, float light, float own, float dark) {
	float bend = (paint_noise(flow * vec2(0.55, 0.8) + own * 13.0) - 0.5) * 1.5;
	vec2 lane = vec2(flow.x * 0.55, flow.y * 2.7 + bend) + own * 29.0;
	float broad = paint_noise(lane);
	float fine = paint_noise(lane * vec2(1.2, 2.6) + 47.0);
	vec3 tone = mix(water_deep(dark), water_blue(dark), smoothstep(0.10, 0.45, light));
	tone = mix(tone, water_aqua(dark), smoothstep(0.40, 0.86, light));
	tone = mix(tone, mix(water_night(dark), water_blue(dark), light), melt(0.64, broad) * 0.7);
	tone = mix(tone, water_pale(dark), melt(0.74, 1.0 - broad) * smoothstep(0.30, 0.65, light) * 0.75);
	float shown = smoothstep(0.46, 0.60, paint_noise(lane * vec2(0.9, 0.5) + 61.0));
	return mix(tone, water_foam(dark), smoothstep(-0.02, 0.05, 0.04 * shown - abs(fine - 0.5)) * 0.6);
}

// Round cells: 0 in the middle of a bubble, near 1 between them.
float water_bubbles(vec2 p) {
	vec2 cell = floor(p);
	float nearest = 1.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 other = cell + vec2(float(x), float(y));
			nearest = min(nearest, distance(p, other + vec2(paint_hash(other), paint_hash(other + 31.7))));
		}
	}
	return nearest;
}

// edge   meters to the border, below 0 outside
// wide   meters of foam
// place  a place on the surface, in meters
// Gives the border that the foam leaves, how much is foam, and the paler water under it.
vec3 water_foamed(float edge, float wide, vec2 place) {
	float big = water_bubbles(place / (wide * 1.9));
	float small = water_bubbles(place / (wide * 0.8) + 9.0);
	float cut = edge - wide * (0.55 * big + 0.16 * small);
	float line = wide * (1.25 - 0.95 * big + 0.25 * (0.5 - small));
	// Little bubbles show in thick foam.
	float bubble = smoothstep(-0.05, 0.10, 0.24 - small) * 0.6;
	return vec3(cut, smoothstep(-wide * 0.35, wide * 0.5, line - wide * 0.45 - edge) * (1.0 - bubble) * 0.85, smoothstep(-wide * 0.8, wide * 0.6, line - edge));
}

// lit  from water_lit(). Foam in the shade is blue, or it would look flat.
vec3 water_add_foam(vec3 tone, vec3 foamed, float lit, float dark) {
	tone = mix(tone, water_pale(dark), foamed.z * 0.6);
	vec3 shade = mix(vec3(0.50, 0.66, 0.76), vec3(1.0), smoothstep(0.34, 0.74, lit));
	return mix(tone, water_foam(dark) * shade * mix(WATER_SHINE, 1.0, dark), foamed.y);
}

// Something round but small: pale at its rim, blue in its middle, with a point of light.
vec3 water_small(vec3 normal, vec3 view, float own, float dark) {
	float facing = clamp(dot(normal, view), 0.0, 1.0);
	vec3 tone = mix(water_aqua(dark), water_pale(dark), step(0.55, own));
	tone = mix(water_deep(dark), tone, smoothstep(0.05, 0.6, facing));
	return mix(tone, water_foam(dark) * WATER_SHINE, 0.8 * smoothstep(-0.08, 0.10, 0.20 - length(normal.xy - vec2(-0.25, 0.4))));
}
