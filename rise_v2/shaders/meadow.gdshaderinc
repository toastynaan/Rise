// The colour of the meadow at a place, and where the earth is bare. The
// ground and every blade of grass use it, so that grass grows out of the
// ground without an edge. Include flat_noise.gdshaderinc first.
uniform vec3 meadow_deep : source_color = vec3(0.16, 0.42, 0.16);
uniform vec3 meadow_color : source_color = vec3(0.34, 0.60, 0.18);
uniform vec3 meadow_light : source_color = vec3(0.60, 0.76, 0.24);

vec3 get_meadow(vec2 at) {
	float wide = flat_noise(at * 0.055) * 0.7 + flat_noise(at * 0.19 + 5.0) * 0.3;
	vec3 color = mix(meadow_deep, meadow_color, smoothstep(0.22, 0.46, wide));
	return mix(color, meadow_light, smoothstep(0.56, 0.80, wide));
}

// One ragged edge for every shape on the ground: large waves with small
// teeth.
float get_ragged(vec2 at) {
	return (flat_noise(at * 0.55) - 0.5) * 0.7 + (flat_noise(at * 2.3) - 0.5) * 0.3;
}

// Above BARE the ground is too steep for grass. `steep` is 0 on flat ground.
const float BARE = 0.78;
float get_bareness(vec2 at, float steep, float ragged) {
	return steep * 1.45 + (flat_noise(at * 0.23 + 11.0) - 0.5) * 0.5 + ragged * 0.18;
}
