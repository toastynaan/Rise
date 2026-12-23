// The view while the world stands still: cold, nearly without colour, with
// frost that creeps in from the edges. Used by StillView.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength = 0.0;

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
	vec3 seen = texture(screen, SCREEN_UV).rgb;
	float light = dot(seen, vec3(0.3, 0.59, 0.11));
	vec3 cold = mix(vec3(light), seen, 0.22) * vec3(0.78, 0.95, 1.18) + vec3(0.0, 0.01, 0.03);
	vec2 from_middle = SCREEN_UV - 0.5;
	float out_there = length(from_middle * vec2(1.0, 0.9)) * 1.45;
	float crystals = noise(SCREEN_UV * vec2(34.0, 20.0)) * 0.6 + noise(SCREEN_UV * vec2(90.0, 54.0)) * 0.4;
	float frost = smoothstep(0.72, 1.15, out_there + (crystals - 0.5) * 0.4);
	cold = mix(cold, vec3(0.72, 0.87, 0.98) * (0.55 + 0.45 * crystals), frost * 0.55);
	COLOR = vec4(mix(seen, cold, strength), 1.0);
}
