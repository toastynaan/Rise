// Solid ice: spikes, chunks, crystals, bars and blocks. Every instance has
//   COLOR            its tint
//   INSTANCE_CUSTOM  x = seed, y = how much it glows (0 to 1)
// Used by FrostLook.ice().
shader_type spatial;

uniform vec3 deep_color : source_color = vec3(0.07, 0.27, 0.42);
uniform vec3 pale_color : source_color = vec3(0.72, 0.90, 0.98);
uniform float grain = 3.0;
// Closer to the camera than this it starts to dissolve, in meters.
uniform float near_fade = 2.4;
// For a mesh that is not in a MultiMesh.
uniform vec3 single_tint = vec3(1.0);
uniform bool use_single_tint = false;

varying vec3 rest;
varying flat float seed;
varying flat float glow;
varying flat vec3 tint;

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
	mat3 size = mat3(MODEL_MATRIX);
	rest = VERTEX * vec3(length(size[0]), length(size[1]), length(size[2]));
	seed = INSTANCE_CUSTOM.x * 17.0;
	glow = INSTANCE_CUSTOM.y;
	tint = COLOR.rgb;
	if (use_single_tint) {
		tint = single_tint;
		seed = 3.0;
		glow = 0.0;
	}
}

void fragment() {
	// Flat faces, whatever the mesh says.
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(NORMAL, VIEW) < 0.0) {
		NORMAL = -NORMAL;
	}
	float cloud = noise(rest * grain + seed) * 0.65 + noise(rest * grain * 3.1 + seed) * 0.35;
	float flaw = 1.0 - smoothstep(0.0, 0.05, abs(noise(rest * grain * 1.3 + seed * 2.0) - 0.5));
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 body = mix(deep_color, pale_color, clamp(cloud * 0.75 + edge * 0.35, 0.0, 1.0)) * tint;
	ALBEDO = mix(body, pale_color * tint, flaw * 0.45);
	ROUGHNESS = 0.1 + cloud * 0.25;
	SPECULAR = 0.85;
	EMISSION = body * (0.10 + glow * 0.8) + pale_color * tint * (edge * 0.22 + flaw * glow * 0.6);
	// Right before the camera it must not fill the view.
	float near = length(VERTEX);
	if (near < near_fade && fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5453) > (near - 0.8) / (near_fade - 0.8)) {
		discard;
	}
}
