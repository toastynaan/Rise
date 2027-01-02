// The sword of the Blade school: black steel with light in it. Used by SpiritSword.
// The shape, and what its UVs mean, come from art_source/blade_sword/build_sword.py:
//   UV.x   0 at the cutting edge, 1 at the middle of the blade
//   UV.y   0 at the guard, 1 at the point
//   UV2.x  0 for the blade, 1 for guard, grip and pommel
//   UV2.y  1 where it is made of light
//
// The steel is the same in every school. The light is white, until a Fusion gives
// it a colour: that is what mid and core are.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://schools/blade/shared/spirit_steel.gdshaderinc"

uniform vec3 mid : source_color = vec3(0.89, 0.9, 0.93);
uniform vec3 core : source_color = vec3(1.0);
// Above 1 the light blooms.
uniform float shine = 1.75;

const vec3 BLACK = vec3(0.0035, 0.004, 0.0055);
const vec3 DARK = vec3(0.011, 0.012, 0.016);
const vec3 WORN = vec3(0.045, 0.049, 0.060);
const vec3 BARE = vec3(0.46, 0.48, 0.53);

varying vec3 rest;

void vertex() {
	rest = VERTEX;
}

void fragment() {
	float presence = get_presence(rest);
	if (presence < 0.0) {
		discard;
	}
	vec3 way = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float light = dot(way, normalize(vec3(-0.35, 0.8, 0.45))) * 0.5 + 0.5;
	vec3 steel = mix(BLACK, DARK, step(0.42, light));
	steel = mix(steel, WORN, step(0.86, light));
	// Where it is worn, bare metal shows in long scratches.
	float scratch = paint_noise(vec2(rest.z * 7.0 + life.w * 9.0, rest.x * 46.0)) * 0.6 + paint_noise(vec2(rest.z * 19.0, rest.x * 90.0 + life.w * 5.0)) * 0.4;
	// From far away they are finer than a pixel, and would flicker.
	scratch = mix(scratch, 0.5, smoothstep(0.15, 0.5, fwidth(rest.x * 46.0)));
	steel = mix(steel, WORN, step(0.62, scratch));
	// Its cutting edges are ground bright. They take a little of the light.
	float is_blade = step(UV2.x, 0.5);
	float edge = is_blade * step(UV.x, 0.11 + 0.07 * step(0.5, scratch));
	steel = mix(steel, mix(BARE, mid, 0.35), edge);
	// The light runs from the gem to the point.
	float flow = paint_noise(vec2(rest.z * 8.0 + TIME * 2.6 + life.w * 17.0, rest.x * 30.0 + life.w * 5.0));
	vec3 glow = mix(mid, mix(mid, core, 0.75), step(0.62, flow)) * shine;
	vec3 tone = mix(steel, glow, step(0.5, UV2.y));
	ALBEDO = mix(tone, core * shine, max(life.z, step(presence, 0.045)));
}
