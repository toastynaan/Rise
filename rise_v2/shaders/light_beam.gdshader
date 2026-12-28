// A pillar of light, brightest along its middle and gone at its top. It
// covers what is behind it instead of adding to it, or nobody would see it
// in front of a bright sky. The fog does not dim it. It fades when the
// player is near: from there the place itself is what to look at. Used by
// LightBeam.
shader_type spatial;
render_mode blend_mix, unshaded, cull_back, depth_draw_never, fog_disabled, shadows_disabled;

uniform vec3 beam_color : source_color = vec3(1.0, 0.8, 0.4);
uniform float strength = 1.0;

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float height = clamp(1.0 - UV.y * 1.0, 0.0, 1.0);
	float drift = 0.85 + 0.15 * sin(TIME * 1.4 + height * 30.0);
	float far = smoothstep(16.0, 42.0, length(NODE_POSITION_WORLD.xz - CAMERA_POSITION_WORLD.xz));
	ALBEDO = beam_color * mix(vec3(1.0, 0.86, 0.55), vec3(1.5), pow(facing, 6.0));
	ALPHA = clamp(pow(facing, 1.6) * smoothstep(0.0, 0.85, 1.0 - height) * drift * strength * far * 1.5, 0.0, 1.0);
}
