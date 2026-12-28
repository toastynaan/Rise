// Solid ice: spikes, chunks, crystals, bars and blocks. Every instance has
//   COLOR            its tint
//   INSTANCE_CUSTOM  x = seed, y = how much it glows (0 to 1)
// Used by FrostLook.ice().
shader_type spatial;
render_mode unshaded, fog_disabled;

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
	// Flat faces, whatever the mesh says. Each has one tone of its own, as
	// on a cut stone.
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(face, VIEW) < 0.0) {
		face = -face;
	}
	vec3 way = normalize((INV_VIEW_MATRIX * vec4(face, 0.0)).xyz);
	float own = hash(floor(way * 5.0 + 0.5) + floor(seed));
	float light = dot(way, normalize(vec3(-0.35, 0.8, 0.45))) * 0.5 + 0.5 + (own - 0.5) * 0.3;
	vec3 mid_color = mix(deep_color, pale_color, 0.55);
	vec3 color = mix(deep_color, mid_color, step(0.4, light));
	color = mix(color, pale_color, step(0.7, light));
	// Clouds and flaws inside, with hard borders.
	float cloud = noise(rest * grain + seed) * 0.65 + noise(rest * grain * 3.1 + seed) * 0.35;
	color = mix(color, color * 0.72, step(0.6, cloud) * 0.6);
	float flaw = step(abs(noise(rest * grain * 1.3 + seed * 2.0) - 0.5), 0.018);
	// A bar of white crosses each face at a slant.
	float slant = fract((rest.x * 0.7 + rest.y + rest.z * 0.4) * 1.1 + own * 3.0);
	float glint = step(0.86, slant) * step(0.4, light);
	color = mix(color, vec3(1.0), max(flaw * 0.6, glint * 0.75));
	float edge = 1.0 - clamp(dot(face, VIEW), 0.0, 1.0);
	color = mix(color, deep_color * 0.5, step(0.93, edge));
	ALBEDO = color * tint * (1.0 + glow * 0.55);
	// Right before the camera it must not fill the view.
	float near = length(VERTEX);
	if (near < near_fade && fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5453) > (near - 0.8) / (near_fade - 0.8)) {
		discard;
	}
}
