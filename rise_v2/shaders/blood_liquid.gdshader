shader_type spatial;
// Wet blood that has a shape: lances, leeches, drops, hands and the wave.
// It is dark in the middle, shines, and its outline catches the light.
// Used by BloodLook.
render_mode cull_back;

uniform vec3 deep : source_color = vec3(0.13, 0.0, 0.004);
uniform vec3 bright : source_color = vec3(0.56, 0.012, 0.025);
uniform float glow = 0.2;
// How far the surface swells in and out, in meters.
uniform float wobble = 0.0;
// How far the body bends from side to side along its length.
uniform float wriggle = 0.0;
// 1 is whole. Toward 0 it breaks up into drops and is gone.
uniform float solid = 1.0;

varying vec3 place;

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
	float phase = NODE_POSITION_WORLD.x * 3.0 + NODE_POSITION_WORLD.z * 2.0;
	place = VERTEX;
	VERTEX += NORMAL * wobble * (noise(VERTEX * 5.0 + vec3(0.0, TIME * 3.0, phase * 0.2)) - 0.4) * 2.0;
	VERTEX.x += sin(VERTEX.y * 11.0 + TIME * 16.0 + phase) * wriggle;
}

void fragment() {
	float grain = noise(place * 7.0 + vec3(0.0, -TIME * 2.5, 0.0));
	if (solid < 1.0 && grain * 0.8 + noise(place * 19.0) * 0.2 > solid) {
		discard;
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(deep, bright, clamp(grain * 0.7 + rim * 0.5, 0.0, 1.0));
	ROUGHNESS = 0.12;
	SPECULAR = 0.8;
	EMISSION = bright * (rim * 0.8 + grain * 0.25) * glow;
}
