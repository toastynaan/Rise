// Tree bark: long dark furrows that run up the trunk, with moss at the foot.
// Used by ForestLook.
shader_type spatial;

uniform vec3 bark_color : source_color = vec3(0.34, 0.26, 0.215);
uniform vec3 furrow_color : source_color = vec3(0.12, 0.095, 0.085);
uniform vec3 moss_color : source_color = vec3(0.2, 0.33, 0.13);

varying vec3 place;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	float around = atan(place.z, place.x) * 3.0;
	float furrow = noise(vec2(around * 3.0, place.y * 0.9)) * 0.65 + noise(vec2(around * 8.0, place.y * 3.0)) * 0.35;
	vec3 color = mix(furrow_color, bark_color, smoothstep(0.3, 0.7, furrow));
	float moss = smoothstep(0.45, 0.8, noise(vec2(around, place.y * 1.3 + 9.0))) * (1.0 - smoothstep(0.6, 3.2, place.y));
	ALBEDO = mix(color, moss_color, moss * 0.8);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
