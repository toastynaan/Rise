// A shaft of pale light from a crack in the vault, or its pool on the ground.
// The mesh is a cone without caps, wider at its foot. Used by CryptLight.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 light_color : source_color = vec3(0.75, 0.85, 0.90);
uniform float strength = 0.14;

varying float height;

void vertex() {
	height = UV.y;
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float away = length(VERTEX);
	float bands = 0.75 + 0.25 * step(0.35, facing);
	// Gone right in front of the camera, and dimmer far away.
	float near = smoothstep(5.0, 16.0, away);
	float far = 1.0 - 0.65 * smoothstep(60.0, 220.0, away);
	ALBEDO = light_color * smoothstep(0.02, 0.5, facing) * bands * strength * near * far * smoothstep(0.0, 0.35, height) * (1.0 - 0.8 * smoothstep(0.75, 1.0, height));
}
