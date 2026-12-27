// Forest rock: grey stone in layers with moss on top. It follows the world,
// so rocks next to each other look like one cliff. Used by ForestLook.
shader_type spatial;

uniform vec3 rock_color : source_color = vec3(0.21, 0.215, 0.23);
uniform vec3 dark_color : source_color = vec3(0.07, 0.072, 0.082);
uniform vec3 moss_color : source_color = vec3(0.09, 0.15, 0.065);

varying vec3 place;
varying vec3 facing;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(hash(cell), hash(cell + vec3(1.0, 0.0, 0.0)), f.x), mix(hash(cell + vec3(0.0, 1.0, 0.0)), hash(cell + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float high = mix(mix(hash(cell + vec3(0.0, 0.0, 1.0)), hash(cell + vec3(1.0, 0.0, 1.0)), f.x), mix(hash(cell + vec3(0.0, 1.0, 1.0)), hash(cell + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(low, high, f.z);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float layers = noise(vec3(place.x * 0.35, place.y * 1.7, place.z * 0.35));
	float grain = noise(place * 5.0) * 0.6 + noise(place * 13.0) * 0.4;
	vec3 color = mix(dark_color, rock_color, smoothstep(0.2, 0.75, layers * 0.6 + grain * 0.4));
	float moss = smoothstep(0.35, 0.8, facing.y + (noise(place * 1.4) - 0.5) * 0.9);
	ALBEDO = mix(color, moss_color * (0.6 + 0.7 * grain), moss);
	ROUGHNESS = 0.93;
	SPECULAR = 0.25;
}
