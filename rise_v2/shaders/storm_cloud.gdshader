// The underside of a small thundercloud, on a flat square from -1 to 1.
// Used by StormLook. It clears away in front of the camera.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// 0 not there yet or gone, 1 full.
uniform float strength = 0.0;
// 0 to 1: how close the great bolt is.
uniform float darkness = 0.0;
uniform float layer = 0.0;
// The dark patch that it throws on the floor.
uniform bool is_shadow = false;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

float cloud(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 4.0) * 0.3 + noise(p * 4.3 + 9.0) * 0.2;
}

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	float reach = length(place);
	float turn = TIME * (0.25 + layer * 0.1);
	vec2 spun = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * place;
	float body = cloud(spun * 3.2 + layer * 17.0 + TIME * 0.12);
	float shape = smoothstep(1.0, 0.45, reach + (body - 0.5) * 0.7);
	vec3 color = mix(vec3(0.1, 0.105, 0.14), vec3(0.24, 0.24, 0.3), smoothstep(0.35, 0.75, body));
	color *= 1.0 - darkness * 0.75;
	// Slow glows inside the cloud. They never flash.
	float glow = smoothstep(0.55, 0.85, cloud(spun * 1.7 - TIME * 0.5 + layer * 5.0));
	color += vec3(0.5, 0.42, 0.2) * glow * (0.35 + darkness * 0.9);
	if (is_shadow) {
		color = vec3(0.01, 0.01, 0.02);
		shape = smoothstep(1.0, 0.4, reach + (body - 0.5) * 0.4) * 0.75;
	}
	ALBEDO = color;
	ALPHA = shape * strength * (0.55 + 0.25 * darkness) * smoothstep(3.0, 8.0, length(VERTEX));
}
