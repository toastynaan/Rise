// A crystal: flat facets, each with one tone, dark at the foot and bright at
// the tip, with a streak of light inside. Used by DepthsLook.
//
// `charge` from 0 to 1 is set for each crystal on its own. It turns the whole
// crystal white just before it bursts.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/forest_light.gdshaderinc"
#include "res://shaders/near_fade.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.06, 0.05, 0.22);
uniform vec3 mid_color : source_color = vec3(0.32, 0.28, 0.85);
uniform vec3 tip_color : source_color = vec3(0.72, 0.70, 1.0);
uniform float shine = 0.7;
// The height at which it has the colour of its tip.
uniform float tall = 3.6;
instance uniform float charge = 0.0;

varying vec3 own_place;
varying vec3 facing;

void vertex() {
	own_place = VERTEX;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (!IN_SHADOW_PASS && is_too_near(length(VERTEX), vec2(1.6, 3.4), FRAGCOORD.xy)) {
		discard;
	}
	float facet = flat_hash(floor(facing.xz * 5.0 + 0.5));
	float high = clamp(own_place.y / tall, 0.0, 1.0);
	float tone = high * 0.75 + facet * 0.38 - 0.10 + 0.10 * facing.y;
	vec3 color = mix(deep_color, mid_color, flat_step(0.24, tone));
	color = mix(color, tip_color, flat_step(0.68, tone));
	float streak = abs(fract((own_place.x - own_place.z) * 0.9 + own_place.y * 0.22 + facet) - 0.5);
	color = mix(color, tip_color, 0.6 * (1.0 - flat_step(0.045, streak)) * step(0.35, facet));
	float beat = 0.9 + 0.1 * sin(TIME * 1.3 + facet * 6.0);
	color = mix(color, vec3(1.0), charge * 0.75);
	ALBEDO = color * 0.7;
	EMISSION = color * shine * beat * mix(0.35, 1.0, high) + tip_color * charge * 1.8;
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5;
}
