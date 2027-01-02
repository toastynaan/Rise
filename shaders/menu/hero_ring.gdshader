// The ring of light a character stands in on the character screen. On a flat
// quad of 5 meters. Used by HeroStage.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 light_color : source_color = vec3(0.4, 0.53, 1.0);

float ring(float away, float radius, float half_width) {
	return hard(0.0, 1.0 - abs(away - radius) / half_width);
}

void fragment() {
	vec2 p = (UV - 0.5) * 5.0;
	float away = length(p);
	float around = atan(p.y, p.x) / 6.28318 + 0.5;
	float heat = ring(away, 1.12, 0.022) + ring(away, 1.22, 0.008) * 0.8 + ring(away, 0.86, 0.008) * 0.7;
	// Pieces of a second ring that go around slowly.
	float turning = fract(around * 3.0 + TIME * 0.03);
	heat += ring(away, 1.34, 0.014) * step(turning, 0.55) * 0.8;
	float ticks = step(0.5, fract(around * 72.0 - TIME * 0.12)) * ring(away, 0.97, 0.030) * 0.35;
	// Light spills over the ground to both sides of the ring.
	float spill = exp(-abs(away - 1.12) * 5.0) * 0.55 + exp(-away * 1.8) * 0.30;
	// Cracks run out from it.
	float crack = hard(0.80, paint_noise(vec2(around * 46.0, away * 0.7)) * (1.0 - smoothstep(1.1, 2.1, away)) * step(1.1, away) + 0.12);
	vec3 bright = mix(light_color, vec3(1.0), 0.55);
	ALBEDO = bright * (heat * 1.5 + ticks) + light_color * (spill + crack * 0.5);
	ALBEDO *= 1.0 - smoothstep(1.9, 2.5, away);
}
