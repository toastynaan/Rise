// A piece of the ground that Force has torn out: flat faces in three tones, a
// pale edge on top and lines of gold where the power holds it together. Used
// by ForceLook.stone().
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

uniform vec3 stone_color : source_color = vec3(0.42, 0.37, 0.36);
uniform vec3 vein_color : source_color = vec3(1.0, 0.7, 0.2);
// How brightly the lines burn. 0 for plain stone.
uniform float veins = 0.0;

varying vec3 rest;
varying vec3 turned_normal;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(cell), hash(cell + vec3(1.0, 0.0, 0.0)), f.x), mix(hash(cell + vec3(0.0, 1.0, 0.0)), hash(cell + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash(cell + vec3(0.0, 0.0, 1.0)), hash(cell + vec3(1.0, 0.0, 1.0)), f.x), mix(hash(cell + vec3(0.0, 1.0, 1.0)), hash(cell + vec3(1.0)), f.x), f.y), f.z);
}

void vertex() {
	rest = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	turned_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float patches = step(0.52, noise(rest * 2.6 + 3.0));
	vec3 color = stone_color * mix(0.78, 1.0, patches);
	color = mix(color, stone_color * 1.55, step(0.6, turned_normal.y));
	float line = abs(noise(rest * 2.1 + 11.0) - 0.5);
	float crack = 1.0 - smoothstep(0.012, 0.018, line);
	float glow = 1.0 - smoothstep(0.03, 0.036, line);
	ALBEDO = mix(color, stone_color * 0.22, crack);
	ROUGHNESS = 0.95;
	float beat = 0.75 + 0.25 * sin(TIME * 6.0 + rest.y * 4.0);
	EMISSION = vein_color * veins * beat * (crack * 1.6 + (glow - crack) * 0.35);
}
