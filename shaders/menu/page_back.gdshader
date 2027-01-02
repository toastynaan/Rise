// What lies behind a page of the main menu: night blue, large faint crystals in
// the corners and a little violet light from below. Used by MenuPage.
shader_type canvas_item;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 night : source_color = vec3(0.035, 0.040, 0.115);
uniform vec3 day : source_color = vec3(0.085, 0.095, 0.240);
uniform vec3 violet : source_color = vec3(0.34, 0.12, 0.80);

// 1 inside a diamond of this size.
float crystal(vec2 p, vec2 half_size) {
	vec2 share = abs(p) / half_size;
	return hard(0.0, 1.0 - share.x - share.y);
}

void fragment() {
	vec2 at = (UV - 0.5) * vec2(1.0 / SCREEN_PIXEL_SIZE.x * SCREEN_PIXEL_SIZE.y, 1.0);
	vec3 color = mix(day, night, smoothstep(0.0, 0.85, length(at * vec2(0.8, 1.2) - vec2(0.0, 0.05))));
	// Two tones on each crystal, split by its ridge.
	vec2 right = at - vec2(0.86, 0.50);
	color += violet * crystal(right, vec2(0.30, 0.44)) * mix(0.10, 0.24, step(right.x, -0.03));
	vec2 small = at - vec2(0.60, 0.56);
	color += violet * crystal(small, vec2(0.10, 0.22)) * mix(0.10, 0.20, step(small.x, 0.0));
	vec2 left = at - vec2(-0.92, -0.46);
	color += violet * crystal(left, vec2(0.24, 0.40)) * mix(0.05, 0.10, step(left.x, 0.02));
	color += violet * 0.16 * smoothstep(0.25, 0.75, at.y + 0.12 * paint_noise(vec2(at.x * 2.0 + TIME * 0.05, 1.0)));
	COLOR = vec4(color, 1.0);
}
