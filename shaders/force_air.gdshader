shader_type spatial;
// Air that Force has bent. What lies behind the shape is shifted, most at
// its rim, and the rim glows faintly.
// Used by ForceFx for domes, bolts, wells and panes.
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec4 tint : source_color = vec4(0.455, 0.518, 1.0, 1.0);
uniform float bend = 0.03;
uniform float glow = 0.5;
// How sharp the glowing rim is.
uniform float rim_power = 2.5;
uniform float opacity = 1.0;

void fragment() {
	float away = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(away, rim_power);
	vec2 shift = NORMAL.xy * vec2(1.0, -1.0) * bend * (0.3 + rim) * opacity;
	vec3 behind = textureLod(screen, clamp(SCREEN_UV - shift, 0.001, 0.999), 0.0).rgb;
	// The rim is painted: a thin bright line and a flat band inside it.
	float strong = clamp(glow * 1.6, 0.0, 1.0) * opacity;
	float ripple = sin(TIME * 14.0 + NORMAL.y * 7.0) * 0.02;
	float band = hard(0.66 + (1.0 - opacity) * 0.2 + ripple, away);
	float line = hard(0.82 + ripple, away);
	vec3 color = mix(behind, mix(behind, tint.rgb, 0.45), band * strong);
	ALBEDO = mix(color, mix(tint.rgb, vec3(0.93, 0.95, 1.0), 0.55), line * strong);
	ALPHA = clamp(opacity * 1.5, 0.0, 1.0) * step(0.02, 1.0 - away);
}
