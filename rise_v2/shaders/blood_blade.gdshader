shader_type spatial;
// The guillotine: blood that runs down into a bright edge. Its top is
// ragged and still flowing. Used by CrimsonShapes.
render_mode cull_disabled;

uniform vec3 deep : source_color = vec3(0.1, 0.0, 0.004);
uniform vec3 bright : source_color = vec3(0.62, 0.012, 0.025);
uniform vec3 edge : source_color = vec3(1.0, 0.15, 0.13);

varying vec3 place;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float strands(float x) {
	float cell = floor(x);
	float f = fract(x);
	return mix(hash(cell), hash(cell + 1.0), f * f * (3.0 - 2.0 * f));
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	// How far above the slanted edge, from 0 to 1. UV.y holds it.
	float up = UV.y;
	float strand = strands(place.x * 7.0) * 0.6 + strands(place.x * 19.0) * 0.4;
	float top = 0.62 + 0.38 * strands(place.x * 5.0 + 3.0) + 0.05 * sin(TIME * 9.0 + place.x * 8.0);
	if (up > top) {
		discard;
	}
	float run = 0.5 + 0.5 * sin(place.y * 5.0 + TIME * 14.0 + strand * 20.0);
	float hot = exp(-up * 9.0);
	ALBEDO = mix(deep, bright, clamp(strand * 0.6 + run * 0.25, 0.0, 1.0));
	ROUGHNESS = 0.14;
	SPECULAR = 0.8;
	EMISSION = bright * (0.12 + 0.35 * strand * run) + edge * hot * 0.55;
}
