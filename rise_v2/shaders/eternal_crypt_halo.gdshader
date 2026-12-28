// The glow of the fire in the air around the vault door: a few flat rings of
// light, wide and low. It shows through the haze, because it is the goal. It
// fades when the player is near. Used by VaultGate.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

uniform vec3 fire_color : source_color = vec3(1.0, 0.42, 0.13);
uniform float strength = 0.62;

void fragment() {
	vec2 at = (UV - vec2(0.5, 0.60)) * vec2(1.35, 1.0);
	float gap = length(at) * 2.0;
	float rays = 0.03 * sin(atan(at.y, at.x) * 11.0 + sin(TIME * 0.25) * 0.8);
	float glow = pow(clamp(1.0 - gap - rays, 0.0, 1.0), 1.6);
	float rings = 0.55 * glow + 0.18 * smoothstep(0.30, 0.32, glow) + 0.22 * smoothstep(0.58, 0.60, glow);
	float away = smoothstep(18.0, 90.0, length(VERTEX));
	ALBEDO = fire_color * rings * strength * mix(0.45, 1.0, away) * (0.96 + 0.04 * sin(TIME * 1.3));
}
