// The cold wind of Frost Breath: long pale strokes that race away from the mouth. Each
// lane has a speed and a length of its own. UV.x goes around the cone, UV.y is 0 at the
// mouth and 1 at its end. See breath_look.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/water/shared/water.gdshaderinc"

uniform float speed = 1.0;
uniform float meters = 4.0;
uniform float opacity = 0.0;

const float LANES = 22.0;

void fragment() {
	float wave = (paint_noise(vec2(UV.y * 3.0 - TIME * 2.0 * speed, 2.0)) - 0.5) * 0.05 * UV.y;
	float place = fract(UV.x + wave) * LANES;
	float lane = floor(place);
	float own = paint_hash(vec2(lane, 7.0 * speed));
	float across = abs(fract(place) - 0.5) * 2.0;
	float along = fract(UV.y * meters * 0.26 + own * 5.0 - TIME * 1.9 * speed * (0.75 + 0.5 * own));
	// Thin behind, thick in front.
	float room = smoothstep(0.1 + 0.3 * own, 0.9, along) * smoothstep(1.0, 0.9, along);
	float heat = 1.0 - across / max(room, 0.001);
	heat *= step(0.12, own);
	heat -= smoothstep(0.72, 1.0, UV.y) * 1.1 + (1.0 - opacity) * 1.2;
	// Nothing right in front of the camera.
	heat -= (1.0 - smoothstep(1.2, 2.6, length(VERTEX))) * 1.3;
	float inside = hard(0.0, heat);
	vec3 tone = mix(vec3(0.16, 0.52, 0.86), vec3(0.50, 0.82, 0.97), hard(0.22, heat));
	tone = mix(tone, vec3(0.90, 0.98, 1.0) * WATER_SHINE, hard(0.5, heat));
	// A thin cold haze fills the cone between the strokes.
	float haze = (1.0 - UV.y) * 0.13 * opacity * smoothstep(1.2, 3.0, length(VERTEX));
	ALBEDO = tone * inside + vec3(0.45, 0.75, 0.95) * haze * (1.0 - inside);
	ALPHA = max(inside, haze);
	PREMUL_ALPHA_FACTOR = 1.0;
}
