// The flying crescent of a cutting wave: a white edge, a body of steel that
// frays into brush strokes behind it, and a dark border. Used by SlashWave.
// The front of the wave is the -Z edge of the flat quad it is drawn on.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 ink : source_color = vec3(0.1, 0.14, 0.27);
uniform vec3 deep : source_color = vec3(0.35, 0.47, 0.75);
uniform vec3 mid : source_color = vec3(0.77, 0.85, 1.0);
uniform vec3 core : source_color = vec3(1.0);
// Half the size of the quad in meters. Keeps the stroke the same on wide and
// narrow waves.
uniform float half_width = 1.9;
uniform float half_depth = 1.2;
uniform float fade = 1.0;
// 0 when it leaves the blade. It snaps open to 1.
uniform float open = 1.0;
uniform float seed = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float x = p.x / max(open, 0.05);
	float belly = clamp(1.0 - x * x, 0.0, 1.0);
	// The edge is a deep bow. `behind` is the distance behind it, in meters.
	float behind = (p.y + 0.96) * half_depth - x * x * half_width * 0.62;
	float bristle = paint_noise(vec2(x * half_width * 7.0 + seed, behind * 0.8 - TIME * 9.0)) * 0.6 + paint_noise(vec2(x * half_width * 19.0 + seed, 0.0)) * 0.4;
	float room = 0.62 * pow(belly, 0.7) * (0.4 + 0.95 * bristle) + 0.0005;
	float inward = behind / room;
	float heat = clamp(min(inward * 9.0, 1.0 - inward), 0.0, 1.0) * 1.32;
	// Loose strokes of air that lag behind.
	// They end in a point and stay behind the full part of the bow.
	float hair = step(0.76, paint_hash(vec2(floor(x * half_width * 6.0), floor(seed * 10.0))));
	float tail = 1.0 - clamp((behind - room) / (0.75 * belly), 0.0, 1.0);
	float lane = 1.0 - abs(fract(x * half_width * 6.0) - 0.5) * 6.0 / max(tail, 0.01);
	heat = max(heat, lane * hair * step(room, behind) * smoothstep(0.45, 0.7, belly) * 0.6);
	heat -= (1.0 - smoothstep(0.0, 0.3, fade)) * (0.4 + bristle);
	vec4 done = paint(heat, ink, deep, mid, core * 1.2);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
