// The fire on the head of the Kindled: tongues that rise from around his head,
// melt into each other and roll up into hooks, with a flat bright heart and thin
// lines in it. Its colours are those of Fire.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/fire/shared/flame.gdshaderinc"
#include "res://shaders/paint.gdshaderinc"
#include "res://shaders/kindled/head_strip.gdshaderinc"

const int TONGUES = 10;
const int WHIRLS = 8;
// How sharply two tongues meet. Lower melts them together more.
const float MEETS = 7.0;
// How many times a second a tongue starts again.
uniform float climbs = 0.62;
uniform float curls = 2.9;
uniform float brightness = 1.25;

varying float near;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = strip_corner(UV, MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD, INV_VIEW_MATRIX[0].xyz, 0.0);
	near = far_enough(length(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz));
}

float side_of(int n) {
	return n % 2 == 0 ? 1.0 : -1.0;
}

// Turns the place `p` around whirls that climb both borders of the fire. This is
// what rolls the tongues up into hooks.
vec2 curled(vec2 p, float time, float high) {
	for (int n = 0; n < WHIRLS; n++) {
		float own = paint_hash(vec2(float(n), 1.3));
		float age = fract(float(n) / float(WHIRLS) + time * 0.8 + own * 0.07);
		vec2 eye = vec2(side_of(n) * (0.62 - 0.34 * age + 0.16 * (own - 0.5)), (0.16 + 0.80 * age) * high);
		float size = 0.20 + 0.15 * own;
		vec2 off = p - eye;
		float turn = side_of(n) * curls * smoothstep(0.0, 0.2, age) * exp(-dot(off, off) / (size * size));
		float c = cos(turn);
		float s = sin(turn);
		p = eye + vec2(off.x * c - off.y * s, off.x * s + off.y * c);
	}
	return p;
}

// 1 in the middle of a tongue and 0 on its border. It is a drop: round below and
// drawn out to a point above.
float tongue(vec2 off, float size) {
	off /= max(size, 0.001);
	float up = max(off.y, 0.0);
	return 1.0 - length(vec2(off.x * (1.0 + 0.5 * up), min(off.y, 0.0) + up * 0.52));
}

// `p` is in half widths of the band, from the foot up, so that round stays round.
float heat_at(vec2 p, float time, float high) {
	vec2 wave = texture(flame_noise, vec2(p.x * 0.20, p.y * 0.17 - time * 0.5)).rg - 0.5;
	vec2 at = curled(p + wave * 0.34, time, high);
	// The fire that is always there, around his head.
	float sum = exp(MEETS * tongue(at - vec2(0.0, 0.30 * high), 0.60));
	for (int n = 0; n < TONGUES; n++) {
		float own = paint_hash(vec2(float(n), 5.1));
		float age = fract(float(n) / float(TONGUES) + time + own * 0.06);
		float aside = side_of(n) * (0.10 + 0.50 * own) * smoothstep(0.0, 0.35, age) * (1.0 - 0.45 * age);
		float size = (0.30 + 0.18 * own) * smoothstep(0.0, 0.18, age) * pow(1.0 - age, 0.65);
		sum += exp(MEETS * max(tongue(at - vec2(aside, (0.24 + 0.66 * age) * high), size), -2.0));
	}
	return log(sum) / MEETS;
}

float below_line(float line, float heat) {
	return (1.0 - hard(0.05, line)) * smoothstep(0.34, 0.46, heat);
}

void fragment() {
	float high = tall / wide;
	vec2 p = vec2(UV.x * 2.0 - 1.0, UV.y * high);
	float heat = heat_at(p, TIME * climbs, high);
	heat -= (1.0 - strength) * 1.3;
	heat -= smoothstep(0.88, 1.0, abs(p.x)) + smoothstep(0.94, 1.0, UV.y) + 1.0 - smoothstep(0.0, 0.06, UV.y);
	float cover = hard(0.0, heat);
	// Higher up it is cooler.
	float warmth = heat - UV.y * 0.16 + 0.05;
	vec3 tone = mix(tip_color * 1.3, warm_color * 1.15, hard(0.07, warmth));
	tone = mix(tone, hot_color * flame_glow, hard(0.17, warmth));
	tone = mix(tone, core_color * flame_glow * brightness, hard(0.31, warmth));
	// Thin lines in the heart, where one tongue lies on another.
	float lines = abs(fract(heat * 4.3 + 0.25) - 0.5);
	tone = mix(tone, hot_color * flame_glow * 1.05, below_line(lines, heat) * 0.85);
	cover *= near;
	ALBEDO = tone * cover;
	ALPHA = cover;
	PREMUL_ALPHA_FACTOR = 1.0;
}
