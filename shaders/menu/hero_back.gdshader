// The dark behind a character on the character screen: a soft light in its
// colour and faint rising dust. Used by HeroStage.
shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 light_color : source_color = vec3(0.4, 0.53, 1.0);
uniform vec3 night : source_color = vec3(0.030, 0.034, 0.100);
uniform vec3 violet : source_color = vec3(0.30, 0.10, 0.72);

float crystal(vec2 p, vec2 half_size) {
	vec2 share = abs(p) / half_size;
	return hard(0.0, 1.0 - share.x - share.y);
}

void fragment() {
	vec2 at = (UV - 0.5) * vec2(26.0, -14.0);
	vec3 color = night;
	float away = length(at * vec2(0.8, 0.62)) + 0.25 * paint_noise(at * 0.8 + TIME * 0.05);
	color += light_color * (0.11 * exp(-away * away * 0.30) + 0.16 * exp(-away * 1.3));
	// Crystals in the right corner, as on the other pages.
	vec2 right = at - vec2(5.2, -3.1);
	color += violet * crystal(right, vec2(1.6, 2.3)) * mix(0.18, 0.40, step(right.x, -0.15));
	vec2 left = at - vec2(-5.4, 2.9);
	color += violet * crystal(left, vec2(1.3, 2.2)) * mix(0.06, 0.14, step(left.x, 0.1));
	// Dust that rises.
	vec2 cell = vec2(at.x * 2.2, at.y * 1.1 - TIME * 0.16);
	float own = paint_hash(floor(cell));
	vec2 off = fract(cell) - 0.5 - (vec2(own, fract(own * 17.0)) - 0.5) * 0.7;
	float mote = hard(0.0, 1.0 - (abs(off.x) + abs(off.y) * 0.5) / 0.045);
	color += light_color * mote * step(0.80, own) * (0.55 + 0.45 * sin(TIME * 1.3 + own * 50.0)) * (1.0 - smoothstep(2.0, 5.0, away));
	ALBEDO = color;
}
