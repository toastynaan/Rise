// The great ring over the way down. It is so far away most of the time that
// the mist would swallow it, so it brings its own: it takes on some of the
// mist's colour with distance, but never all of it. Stone that faces the
// light in the ring is warm. Used by ForestLandmark.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec3 stone_color : source_color = vec3(0.07, 0.09, 0.16);
uniform vec3 warm_color : source_color = vec3(0.98, 0.62, 0.36);
uniform vec3 mist_color : source_color = vec3(0.22, 0.56, 0.62);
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
	vec3 to_light = light_at - own_place;
	float gap = length(to_light);
	float facing = dot(normalize(own_facing), to_light / gap);
	float lit = step(0.28, facing);
	float edge = step(0.80, facing);
	vec3 color = mix(stone_color, warm_color * 0.55, lit);
	color = mix(color, warm_color, edge);
	color = mix(color, stone_color * 1.7, step(0.55, own_facing.y) * (1.0 - lit));
	ALBEDO = mix(color, mix(mist_color * 0.5, warm_color * 0.5, 0.35), clamp((away - 60.0) / 600.0, 0.0, 0.25) * (1.0 - lit * 0.6));
}
