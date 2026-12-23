// A spirit in the shape of a body, or of anything else: bright at its
// outline, thin in the middle, frayed where it ends below. Used for the
// souls of the Fading, a Twinsoul's echo and the Pale Reaper.
// INSTANCE_CUSTOM  x = seed, y = strength (0 to 1), z = walk phase
// Alone, without a batch, the uniforms single_* are used instead.
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 deep : source_color = vec3(0.16, 0.56, 0.44);
uniform vec3 pale : source_color = vec3(0.62, 1.0, 0.84);
uniform float body = 0.16;
uniform float outline = 0.95;
// Heights between which it fades in, from its feet up.
uniform vec2 fray = vec2(0.0, 0.5);
// It thins out this close to the camera.
uniform vec2 near_fade = vec2(1.5, 4.0);
uniform float arm_swing = 0.5;
uniform float leg_swing = 0.0;
uniform bool is_single = false;
uniform float single_strength = 1.0;
uniform float single_walk = 0.0;

varying vec3 rest;
varying flat vec2 custom;

float wave(vec3 p) {
	return 0.5 + 0.25 * sin(p.y * 7.0 - TIME * 4.0 + p.x * 5.0) + 0.25 * sin(p.y * 13.0 + TIME * 2.6 + p.z * 9.0);
}

void vertex() {
	custom = INSTANCE_CUSTOM.xy;
	float walk = INSTANCE_CUSTOM.z;
	if (is_single) {
		custom = vec2(0.3, single_strength);
		walk = single_walk;
	}
	rest = VERTEX;
	int part = int(UV2.x + 0.5);
	float pivot = 0.0;
	float angle = 0.0;
	if (part == 3 || part == 4) {
		pivot = 1.45;
		angle = sin(walk) * arm_swing * (part == 3 ? 1.0 : -1.0);
	}
	if (part == 5 || part == 6) {
		pivot = 0.8;
		angle = sin(walk) * leg_swing * (part == 5 ? -1.0 : 1.0);
	}
	if (pivot > 0.0) {
		float c = cos(angle);
		float s = sin(angle);
		VERTEX.y -= pivot;
		VERTEX = vec3(VERTEX.x, VERTEX.y * c - VERTEX.z * s + pivot, VERTEX.y * s + VERTEX.z * c);
		NORMAL = vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * s, NORMAL.y * s + NORMAL.z * c);
	}
	float low = 1.0 - smoothstep(fray.x, fray.y + 0.4, rest.y);
	VERTEX.x += sin(TIME * 5.0 + rest.y * 6.0 + custom.x * 30.0) * 0.07 * low;
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float smoke = wave(rest + custom.x * 17.0);
	float near = smoothstep(near_fade.x, near_fade.y, length(VERTEX));
	float light = body * (0.6 + 0.8 * smoke) + outline * edge;
	ALBEDO = mix(deep, pale, clamp(edge * 0.9 + body * 0.6, 0.0, 1.0));
	ALPHA = clamp(light, 0.0, 1.0) * smoothstep(fray.x, fray.y, rest.y + smoke * 0.15) * custom.y * near;
}
