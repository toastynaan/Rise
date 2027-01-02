// How all water is painted, after the pictures in art_source/water/. A body of
// water is one smooth shape. It is lit, so it has a light and a shaded side. Ripples run
// along the stream, and fine foam lies along its borders.
//
//   water_skin()    the body: light and ripples
//   water_foamed()  the foam along a border, and the border that the foam leaves
//   water_lit()     how much light a place gets
//   water_gloss()   the white glint of the sun
//   water_small()   a loose drop
//
// `dark` goes from 0, clear water, to 1: the black water of the whip.

#include "res://shaders/paint.gdshaderinc"

const float WATER_SHINE = 1.0;
const vec3 WATER_SUN = vec3(-0.404, 0.788, 0.465);

vec3 water_night(float dark) { return mix(vec3(0.005, 0.024, 0.040), vec3(0.0006, 0.0008, 0.006), dark); }
vec3 water_deep(float dark) { return mix(vec3(0.010, 0.048, 0.076), vec3(0.0015, 0.0025, 0.020), dark); }
vec3 water_blue(float dark) { return mix(vec3(0.022, 0.085, 0.118), vec3(0.0022, 0.0040, 0.022), dark); }
vec3 water_aqua(float dark) { return mix(vec3(0.055, 0.155, 0.185), vec3(0.0040, 0.0110, 0.050), dark); }
vec3 water_pale(float dark) { return mix(vec3(0.180, 0.300, 0.330), vec3(0.0160, 0.0450, 0.130), dark); }
vec3 water_foam(float dark) { return mix(vec3(0.560, 0.640, 0.650), vec3(0.2000, 0.4000, 0.700), dark); }

// 0 in the shade, 1 in the sun. `normal` points to the camera's side, in view space.
float water_lit(vec3 normal, mat4 to_world) {
	return dot(normalize((to_world * vec4(normal, 0.0)).xyz), WATER_SUN) * 0.5 + 0.5;
}

float water_gloss(vec3 normal, vec3 view, mat4 to_view) {
	vec3 between = normalize(normalize((to_view * vec4(WATER_SUN, 0.0)).xyz) + view);
	return pow(max(dot(normal, between), 0.0), 150.0);
}

// Patterns on water have pixels of the same size as the textures on the ground.
vec2 water_texel(vec2 at) {
	return floor(at * 40.0) / 40.0;
}

// flow   meters along the stream and across it. Move x with the time
// light  from water_lit()
// own    a number of its own, or all water would have the same ripples
vec3 water_skin(vec2 flow, float light, float own, float dark) {
	vec2 at = water_texel(flow) + own * 29.0;
	float swell = paint_noise(at * vec2(0.9, 2.0));
	float ripple = paint_noise(at * vec2(3.4, 8.5) + swell * 2.0) * 0.6 + paint_noise(at * vec2(10.0, 19.0)) * 0.4;
	float lit = light + (swell - 0.5) * 0.35 + (ripple - 0.5) * 0.55;
	vec3 tone = mix(water_night(dark), water_deep(dark), smoothstep(0.0, 0.35, lit));
	tone = mix(tone, water_blue(dark), smoothstep(0.28, 0.62, lit));
	tone = mix(tone, water_aqua(dark), smoothstep(0.58, 0.95, lit));
	// Flecks of light on the ripples that face the sun.
	return mix(tone, water_pale(dark), smoothstep(0.62, 0.84, ripple) * smoothstep(0.45, 0.85, lit) * 0.8);
}

// edge   meters to the border, below 0 outside
// wide   meters of foam
// place  a place on the surface, in meters
// Gives the border that the foam leaves, how much is foam, and the paler water under it.
vec3 water_foamed(float edge, float wide, vec2 place) {
	vec2 at = water_texel(place);
	float rough = paint_noise(at * 7.0) * 0.55 + paint_noise(at * 19.0 + 9.0) * 0.45;
	float cut = edge - wide * 0.9 * rough;
	float foam = smoothstep(0.42, 0.72, rough + 0.52 - edge / (wide * 2.2));
	return vec3(cut, foam * 0.85, smoothstep(wide * 3.0, 0.0, edge) * 0.7);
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
