// A ball of water: bright inside, with deep blue shapes that turn in it, and a thin
// glowing rim. Made for a SphereMesh of radius 1. See water_ball.gd.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

#include "res://schools/water/shared/water.gdshaderinc"

instance uniform float seed = 0.0;
// How much its skin moves.
uniform float wobble : hint_range(0.0, 0.5) = 0.07;
uniform float turning = 1.1;

varying vec3 skin;

void vertex() {
	skin = VERTEX;
	float bump = sin(VERTEX.x * 4.0 + TIME * 7.0 + seed * 9.0) + sin(VERTEX.y * 5.0 - TIME * 6.0) + sin(VERTEX.z * 4.5 + TIME * 5.0);
	VERTEX *= 1.0 + bump * 0.33 * wobble;
}

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float angle = atan(skin.z, skin.x);
	// The stream winds up around it, so there is no seam to see.
	vec2 circle = vec2(cos(angle + TIME * turning), sin(angle + TIME * turning));
	float high = skin.y * 1.6;
	float stream = paint_noise(circle * 1.3 + vec2(high + seed * 7.0, high * 0.6)) * 0.7 + paint_noise(circle * 2.9 + high * 1.7) * 0.3;
	vec3 tone = water_cyan(0.0);
	tone = mix(tone, water_blue(0.0), hard(0.5, stream));
	tone = mix(tone, water_deep(0.0), hard(0.64, stream));
	tone = mix(tone, water_pale(0.0), hard(0.0, 0.035 - abs(stream - 0.42)));
	tone = mix(water_pale(0.0), tone, hard(0.5, facing));
	tone = mix(water_foam(0.0) * 1.25, tone, hard(0.36, facing));
	ALBEDO = tone;
}
