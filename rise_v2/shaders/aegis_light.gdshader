shader_type spatial;
// A plate of ivory light: bright at its rim, almost clear inside, so that the
// crowd behind it stays visible. UV.x is 0 in the middle and 1 at the rim,
// UV2 the place on the plate. Used by AegisLook.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 deep : source_color = vec3(0.93, 0.62, 0.2);
uniform vec3 pale : source_color = vec3(1.0, 0.95, 0.78);
uniform float body = 0.16;
// It thins out this close to the camera.
uniform vec2 near_fade = vec2(2.5, 6.5);
instance uniform float strength = 1.0;

void fragment() {
	float reach = UV.x;
	float rim = smoothstep(0.8, 0.88, reach) * (1.0 - 0.6 * smoothstep(0.95, 1.0, reach));
	float inner = smoothstep(0.62, 0.66, reach) * (1.0 - smoothstep(0.68, 0.72, reach));
	float ridge = (1.0 - smoothstep(0.02, 0.05, abs(UV2.x))) * step(reach, 0.8);
	float bar = (1.0 - smoothstep(0.02, 0.05, abs(UV2.y - 0.12))) * step(reach, 0.62);
	float sheen = 0.5 + 0.5 * sin(UV2.y * 5.0 + UV2.x * 3.0 - TIME * 2.4);
	float light = clamp(rim + inner * 0.45 + max(ridge, bar) * 0.5, 0.0, 1.0);
	float near = smoothstep(near_fade.x, near_fade.y, length(VERTEX));
	ALBEDO = mix(deep, pale, clamp(light * 0.9 + sheen * 0.25, 0.0, 1.0)) * (1.0 + rim * 0.35);
	ALPHA = clamp(light * 0.85 + body * (0.6 + 0.7 * sheen), 0.0, 1.0) * strength * mix(0.2, 1.0, near);
}
