// What lies behind water shows through it, bent and blue. For shapes that stand up.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;

const float WATER_BENDS = 0.03;
// Standing water is drawn as if it were this much closer, in meters. Or a slope would
// swallow its foot.
const float WATER_NEARER = 0.7;

// The place on the screen of a point in the world.
vec4 water_position(vec3 place, mat4 to_view, mat4 to_screen) {
	vec4 seen = to_view * vec4(place, 1.0);
	vec4 at = to_screen * seen;
	float far = length(seen.xyz);
	vec4 nearer = to_screen * vec4(seen.xyz * (1.0 - min(WATER_NEARER / far, 0.5)), 1.0);
	return vec4(at.xy, nearer.z / nearer.w * at.w, at.w);
}

// share  how much of the world shows through, 0 to 1
vec3 water_clear(vec3 tone, vec3 normal, vec2 at, float share, float dark) {
	vec3 behind = textureLod(screen, clamp(at - normal.xy * vec2(1.0, -1.0) * WATER_BENDS, 0.002, 0.998), 0.0).rgb;
	return mix(tone, behind * mix(vec3(0.42, 0.86, 1.08), vec3(0.10, 0.16, 0.30), dark), share);
}
