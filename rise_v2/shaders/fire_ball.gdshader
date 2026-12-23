// A ball of fire with a bright heart, dark crust and soft edge. As `burnt`
// goes from 0 to 1 it breaks up into smoke. Used by FireLook.ball().
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 deep_color : source_color = vec3(0.55, 0.06, 0.01);
uniform vec3 mid_color : source_color = vec3(1.0, 0.36, 0.05);
uniform vec3 core_color : source_color = vec3(1.0, 0.88, 0.55);
uniform float burnt = 0.0;
uniform float brightness = 1.0;
uniform float opacity = 1.0;
// How fine its surface is. Larger balls want more.
uniform float grain = 2.0;
uniform float seed = 0.0;
// 1 for blasts: the middle opens as it burns up, and it is thin near the
// camera, so the fight behind it stays in view.
uniform float blast = 0.0;

varying vec3 rest;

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
	rest = VERTEX;
}

void fragment() {
	vec3 flow = rest * grain + vec3(seed, -TIME * 1.3, seed * 2.0);
	float wave = noise(flow) * 0.6 + noise(flow * 2.6 + 4.0) * 0.4;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = smoothstep(0.05, 0.6, facing + (wave - 0.5) * 0.5);
	float left = mix(1.0, 1.0 - smoothstep(0.0, 0.25, burnt * 1.3 - wave), step(0.001, burnt));
	float heat = clamp(wave * 0.8 + facing * 0.65 - 0.3 - burnt * 0.7, 0.0, 1.0);
	vec3 color = mix(deep_color, mid_color, smoothstep(0.1, 0.5, heat));
	color = mix(color, core_color, smoothstep(0.5, 0.95, heat));
	float far = length(VERTEX);
	float cover = edge * left * mix(0.15, 1.0, smoothstep(1.0, 4.5, far)) * opacity;
	float open = smoothstep(0.0, 0.35, burnt) * smoothstep(0.25, 0.95, facing);
	cover *= 1.0 - blast * (0.2 + 0.7 * open);
	cover *= mix(1.0, 0.25 + 0.75 * smoothstep(4.0, 11.0, far), blast);
	ALBEDO = color * cover * brightness * (1.0 - burnt * 0.6);
	ALPHA = cover * 0.85 * (1.0 - burnt * 0.3);
	PREMUL_ALPHA_FACTOR = 1.0;
}
