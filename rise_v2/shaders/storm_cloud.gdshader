// The underside of a small thundercloud, on a flat square from -1 to 1.
// Used by StormLook. It clears away in front of the camera.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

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
	float shape = 0.74 - reach - (body - 0.5) * 0.75;
	float left = strength * smoothstep(3.0, 8.0, length(VERTEX));
	float cover = hard(0.0, shape - (1.0 - left) * 0.7) * step(0.01, left);
	// Three flat greys, and slow glows that never flash.
	vec3 color = mix(vec3(0.035, 0.035, 0.075), vec3(0.09, 0.09, 0.17), hard(0.45, body));
	color = mix(color, vec3(0.2, 0.2, 0.34), hard(0.6, body));
	color *= 1.0 - darkness * 0.6;
	float glow = cloud(spun * 1.7 - TIME * 0.5 + layer * 5.0);
	color = mix(color, vec3(0.95, 0.72, 0.22), hard(0.68 - darkness * 0.1, glow) * (0.35 + darkness * 0.6));
	float alpha = cover * (0.72 + 0.2 * darkness);
	if (is_shadow) {
		color = vec3(0.01, 0.01, 0.03);
		alpha = hard(0.0, 0.8 - reach - (body - 0.5) * 0.4) * 0.42 * strength;
	}
	vec4 done = vec4(color * alpha, alpha);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
