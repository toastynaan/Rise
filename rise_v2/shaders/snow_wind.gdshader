// The wind of a snow storm: long brush strokes that race round a tube. Every
// lane has a speed and a length of its own. UV.x goes round, UV.y is 0 at the
// top. Used by BlizzardLook.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 ink : source_color = vec3(0.05, 0.17, 0.32);
uniform vec3 deep : source_color = vec3(0.17, 0.52, 0.79);
uniform vec3 mid : source_color = vec3(0.54, 0.86, 1.0);
uniform vec3 core : source_color = vec3(0.95, 0.99, 1.0);
uniform float lanes = 10.0;
uniform float speed = 0.9;
uniform float opacity = 1.0;

void fragment() {
	float wave = sin(UV.x * TAU * 2.0 + TIME * 1.7) * 0.03 + sin(UV.x * TAU * 3.0 - TIME * 2.3) * 0.02;
	float place = (UV.y + wave) * lanes;
	float lane = floor(place);
	float own = paint_hash(vec2(lane, lanes));
	float across = abs(fract(place) - 0.5) * 2.0;
	float along = fract(UV.x * 2.0 + own * 5.0 - TIME * speed * (0.6 + 0.7 * own));
	// Thin at the tail, thick at the head.
	float room = smoothstep(0.3 + 0.35 * own, 0.96, along) * smoothstep(1.0, 0.96, along);
	float heat = (1.0 - across / max(room, 0.001)) * step(0.18, own) * 1.25;
	// Thick near the ground, gone at the top and right before the camera.
	heat -= (1.0 - smoothstep(0.0, 0.4, UV.y)) * 0.9;
	heat -= (1.0 - smoothstep(2.0, 4.5, length(VERTEX))) * 1.2;
	heat -= (1.0 - opacity) * 1.1;
	vec4 done = paint(heat, ink, deep, mid, core * 1.1);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
