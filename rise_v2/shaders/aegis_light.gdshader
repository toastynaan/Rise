shader_type spatial;
// A plate of ivory light: bright at its rim, almost clear inside, so that the
// crowd behind it stays visible. UV.x is 0 in the middle and 1 at the rim,
// UV2 the place on the plate. Used by AegisLook.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.93, 0.62, 0.2);
uniform vec3 pale : source_color = vec3(1.0, 0.95, 0.78);
uniform float body = 0.34;
// It thins out this close to the camera.
uniform vec2 near_fade = vec2(2.5, 6.5);
instance uniform float strength = 1.0;

void fragment() {
	float reach = UV.x;
	float rim = 1.05 - abs(reach - 0.88) / 0.13;
	float inner = (1.0 - abs(reach - 0.66) / 0.05) * 0.62;
	float ridge = (1.0 - abs(UV2.x) / 0.06) * step(reach, 0.8) * 0.8;
	float bar = (1.0 - abs(UV2.y - 0.12) / 0.06) * step(reach, 0.62) * 0.8;
	float near = mix(0.25, 1.0, smoothstep(near_fade.x, near_fade.y, length(VERTEX)));
	float left = clamp(strength, 0.0, 1.2) * near;
	float heat = max(max(rim, inner), max(ridge, bar)) - (1.0 - min(left, 1.0)) * 0.85;
	vec4 done = paint(heat, vec3(0.3, 0.16, 0.015), deep * vec3(0.7, 0.5, 0.3), mix(deep, pale, 0.12), pale * 1.25);
	// Glass between the lines, with one hard band of light that crosses it.
	float sheen = hard(0.72, 0.5 + 0.5 * sin(UV2.y * 5.0 + UV2.x * 3.0 - TIME * 2.4));
	float glass = clamp((body * 1.3 + sheen * 0.22) * left, 0.0, 0.9) * step(reach, 1.0);
	done += vec4(mix(deep, pale, 0.35 + sheen * 0.5) * glass, glass) * (1.0 - done.a);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
