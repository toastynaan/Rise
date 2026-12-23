shader_type spatial;
// A black ball with a violet rim that fades into the air. Used for the Void
// Orb, the Black Moons, the Dead Star and Black Hole.
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.7, 0.3, 1.0);
uniform float rim_power = 2.2;
uniform float glow = 1.0;
uniform float opacity = 1.0;

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - facing, rim_power);
	float line = smoothstep(0.35, 0.6, rim) * smoothstep(1.0, 0.75, rim);
	ALBEDO = mix(vec3(0.006, 0.0, 0.014), mix(tint, vec3(1.0, 0.86, 1.0), line * 0.5) * glow, clamp(rim * 1.4, 0.0, 1.0));
	ALPHA = opacity * smoothstep(0.0, 0.22, facing);
}
