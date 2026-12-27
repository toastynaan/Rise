// The river: dark, fast water with foam along the banks. It turns red as
// the swarm drowns in it. Used by River. UV.x runs along the river in
// meters and UV.y goes from bank to bank, 0 to 1.
shader_type spatial;
render_mode depth_draw_opaque, cull_disabled;

uniform vec3 water_color : source_color = vec3(0.015, 0.045, 0.055);
uniform vec3 shallow_color : source_color = vec3(0.05, 0.12, 0.12);
uniform vec3 blood_color : source_color = vec3(0.22, 0.004, 0.008);
uniform float blood : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = vec2(UV.x, UV.y * 10.4);
	float middle = 1.0 - abs(UV.y * 2.0 - 1.0);
	float flow = TIME * mix(1.2, 3.4, middle);
	float wave = noise(vec2(at.x * 0.6 - flow * 0.6, at.y * 1.1)) * 0.6 + noise(vec2(at.x * 1.8 - flow * 1.8, at.y * 2.6)) * 0.4;
	vec3 color = mix(shallow_color, water_color, smoothstep(0.05, 0.5, middle));
	float stain = smoothstep(0.25, 0.75, noise(vec2(at.x * 0.09 - flow * 0.09, at.y * 0.4)) + blood - 0.35) * blood;
	color = mix(color, blood_color, stain);
	float foam = smoothstep(0.66, 0.8, wave + (1.0 - smoothstep(0.0, 0.14, middle)) * 0.35);
	ALBEDO = mix(color, vec3(0.42, 0.5, 0.5) * mix(vec3(1.0), vec3(1.0, 0.35, 0.35), stain), foam * 0.55);
	ROUGHNESS = mix(0.12, 0.7, foam);
	SPECULAR = 0.6;
	vec2 bump = vec2(noise(vec2(at.x * 1.4 - flow * 1.4, at.y * 2.0)), noise(vec2(at.x * 1.4 - flow * 1.4 + 9.0, at.y * 2.0 + 5.0))) - 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(bump.x * 0.5, 1.0, bump.y * 0.5)), 0.0)).xyz);
}
