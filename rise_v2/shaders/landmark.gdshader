// The great ring over the way down. It is so far away most of the time that
// the haze would swallow it, so it brings its own: it takes on some of the
// haze's colour with distance, but never all of it. The sun lights its stone,
// moss grows on top of it, and what faces the seal in its middle shines gold.
// Used by ForestLandmark.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec3 stone_color : source_color = vec3(0.80, 0.72, 0.58);
uniform vec3 dark_color : source_color = vec3(0.36, 0.35, 0.40);
uniform vec3 moss_color : source_color = vec3(0.40, 0.62, 0.22);
uniform vec3 warm_color : source_color = vec3(1.0, 0.80, 0.36);
uniform vec3 mist_color : source_color = vec3(0.70, 0.88, 0.72);
uniform vec3 sun_way = vec3(-0.5, 0.5, 0.6);
// Where the light hangs, in the ring's own space.
uniform vec3 light_at = vec3(0.0, 23.0, 0.0);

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
	vec3 to_light = light_at - own_place;
	float gold = step(0.80, dot(facing, normalize(to_light)));
	// Its feet and the broken block are out of the seal's reach.
	gold *= step(length(to_light), 26.0);
	float lit = smoothstep(0.0, 0.10, dot(facing, normalize(sun_way)));
	vec3 color = mix(dark_color, stone_color, lit);
	color = mix(color, moss_color * mix(0.6, 1.0, lit), step(0.62, facing.y) * (1.0 - gold));
	color = mix(color, warm_color, gold * 0.85);
	ALBEDO = mix(color, mist_color, clamp((away - 60.0) / 600.0, 0.0, 0.24) * (1.0 - gold * 0.6));
}
