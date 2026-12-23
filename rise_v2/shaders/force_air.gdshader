shader_type spatial;
// Air that Force has bent. What lies behind the shape is shifted, most at
// its rim, and the rim glows faintly.
// Used by ForceFx for domes, bolts, wells and panes.
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec4 tint : source_color = vec4(0.85, 0.72, 0.43, 1.0);
uniform float bend = 0.03;
uniform float glow = 0.5;
// How sharp the glowing rim is.
uniform float rim_power = 2.5;
uniform float opacity = 1.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float ripple = sin(TIME * 14.0 + rim * 12.0) * 0.15 + 0.85;
	vec2 shift = NORMAL.xy * vec2(1.0, -1.0) * bend * (0.3 + rim) * opacity;
	vec3 behind = textureLod(screen, clamp(SCREEN_UV - shift, 0.001, 0.999), 0.0).rgb;
	ALBEDO = behind + tint.rgb * rim * glow * ripple * opacity;
	// The outline must melt into the scene, not end in a hard edge.
	ALPHA = clamp(opacity * 1.5, 0.0, 1.0) * smoothstep(0.02, 0.4, clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}
