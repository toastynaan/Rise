// The palace over the way down. It is so far away most of the time that the
// haze would swallow it, so it brings its own: with distance it takes on some
// of the haze's colour, but never all of it. The sun paints its stone in flat
// tones, copper has gone green, and cold light climbs up from the stair.
// Used by KingdomPalace.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

#include "res://shaders/flat_noise.gdshaderinc"

uniform vec3 stone_color : source_color = vec3(0.86, 0.74, 0.56);
uniform vec3 dark_color : source_color = vec3(0.42, 0.38, 0.42);
uniform vec3 mist_color : source_color = vec3(0.62, 0.80, 0.78);
uniform vec3 cold_color : source_color = vec3(0.30, 0.92, 0.90);
uniform vec3 sun_way = vec3(-0.5, 0.5, 0.6);
// Where the cold light comes from, in the palace's own space, and how far up
// it reaches.
uniform vec3 light_at = vec3(0.0, -11.0, -10.0);
uniform float light_reach = 36.0;
uniform float most_haze = 0.42;
uniform vec3 doom_color : source_color = vec3(0.45, 0.10, 0.08);
uniform float doom = 0.0;

varying vec3 own_place;
varying vec3 own_facing;
varying float away;

void vertex() {
	own_place = VERTEX;
	own_facing = NORMAL;
	away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	vec3 facing = normalize(own_facing);
	float lit = smoothstep(0.0, 0.10, dot(facing, normalize(sun_way)));
	vec2 wall = own_place.xy;
	if (abs(facing.x) > abs(facing.z)) {
		wall = own_place.zy;
	}
	vec2 grid = wall / vec2(3.2, 1.7);
	grid.x += 0.5 * mod(floor(grid.y), 2.0);
	float own = flat_hash(floor(grid) + 17.0);
	vec3 color = mix(dark_color, stone_color, lit) * mix(0.90, 1.08, own);
	vec2 inside = (0.5 - abs(fract(grid) - 0.5)) * vec2(3.2, 1.7);
	float near = 1.0 - smoothstep(40.0, 110.0, away);
	color *= 1.0 - 0.28 * near * (1.0 - smoothstep(0.05, 0.09, min(inside.x, inside.y)));
	// The cold light climbs in flat steps with a ragged edge, never as a blur.
	vec2 aside = (own_place.xz - light_at.xz) / vec2(11.0, 20.0);
	float glow = 1.0 - (own_place.y - light_at.y) / light_reach - dot(aside, aside);
	glow *= smoothstep(-0.5, 0.2, dot(facing, normalize(light_at - own_place)));
	glow = clamp(glow + (flat_noise(wall * 0.45) - 0.5) * 0.05, 0.0, 1.0);
	color += cold_color * pow(floor(glow * 9.0) / 9.0, 1.7) * 1.5;
	color = mix(color, mist_color, clamp((away - 40.0) / 260.0, 0.0, 1.0) * most_haze);
	ALBEDO = mix(color, doom_color * (0.4 + dot(color, vec3(0.4))), doom);
}
