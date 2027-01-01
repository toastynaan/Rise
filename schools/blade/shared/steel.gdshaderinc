// What every cut of the Blade school is painted with: a white-hot edge, a
// silver body, a thin dark outline so that it reads on sunny grass, and a soft
// light around it for the dark.
//
// A shader works out how deep inside the shape a point lies, in meters, and
// steel() paints it. Render with blend_premul_alpha:
//   vec4 done = steel(edge, white, grain, 0.3);
//   ALBEDO = done.rgb; ALPHA = done.a; PREMUL_ALPHA_FACTOR = 1.0;

#include "res://shaders/paint.gdshaderinc"

// Set by blade_paint.gd. A Fusion changes them.
uniform vec3 ink : source_color = vec3(0.08, 0.09, 0.11);
uniform vec3 deep : source_color = vec3(0.52, 0.55, 0.6);
uniform vec3 mid : source_color = vec3(0.89, 0.9, 0.93);
uniform vec3 core : source_color = vec3(1.0);
// Above 1 the edge blooms.
uniform float shine = 1.7;
uniform float outline = 0.03;
// How far its light reaches, in meters.
uniform float halo_reach = 0.16;

// edge   meters to the border: above 0 inside the shape, below 0 outside
// white  1 where it is white-hot
// grain  1 where the silver is in shade
// halo   how strong the light around it is
vec4 steel(float edge, float white, float grain, float halo) {
	float inside = hard(0.0, edge);
	float lined = hard(-outline, edge);
	vec3 tone = mix(mid, deep, clamp(grain, 0.0, 1.0));
	tone = mix(tone, core * shine, clamp(white, 0.0, 1.0));
	tone = mix(ink, tone, inside);
	float cover = lined * mix(0.78, 1.0, inside);
	vec3 light = mix(mid, core, 0.5) * halo * exp(min(edge, 0.0) / halo_reach) * (1.0 - cover);
	return vec4(tone * cover + light, cover);
}
