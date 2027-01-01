// A sword of light and steel: white-hot along its cutting edges, silver in
// between, with light that runs up the blade. Used by SpiritSword. The shape
// and what its UVs mean are in sword_forge.gd.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://schools/blade/shared/spirit_steel.gdshaderinc"

uniform vec3 ink : source_color = vec3(0.08, 0.09, 0.11);
uniform vec3 deep : source_color = vec3(0.52, 0.55, 0.6);
uniform vec3 mid : source_color = vec3(0.89, 0.9, 0.93);
uniform vec3 core : source_color = vec3(1.0);
uniform float shine = 1.75;
// How much of the blade is white edge.
uniform float white_edge = 0.3;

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
	// Light runs from the guard to the point in long, hard-edged tongues.
	float flow = paint_noise(vec2(UV.y * 5.0 - TIME * 2.4 + life.w * 17.0, UV.x * 2.4 + life.w * 5.0));
	vec3 blade = mix(deep, mid, max(step(0.45, light), step(0.56, flow)));
	blade = mix(blade, core * 1.15, step(0.74, flow));
	blade = mix(blade, deep * 0.72, step(0.9, UV.x) * step(UV.y, 0.74));
	blade = mix(blade, core * shine, max(step(UV.x, white_edge), step(0.95, UV.y)));
	// The hilt is dark, so that the blade stands out from it.
	vec3 hilt = mix(mix(ink, deep, 0.12), mix(ink, deep, 0.55), step(0.5, light));
	hilt = mix(hilt, mid, step(0.88, light));
	vec3 tone = mix(blade, hilt, step(0.5, UV2.x));
	tone = mix(tone, core * shine, max(life.z, step(presence, 0.045)));
	ALBEDO = tone;
}
