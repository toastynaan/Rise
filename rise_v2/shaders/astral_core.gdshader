// The core: a small sun in flat steps of gold and white, with a soft rim.
// Used by CoreOrrery.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

#include "res://shaders/flat_noise.gdshaderinc"

varying vec3 own;

void vertex() {
	own = NORMAL;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float flow = flat_noise(own.xy * 3.0 + vec2(own.z * 2.0, TIME * 0.35)) * 0.6 + flat_noise(own.yz * 6.0 - TIME * 0.25) * 0.4;
	vec3 color = mix(vec3(1.0, 0.62, 0.24), vec3(1.0, 0.82, 0.48), smoothstep(0.42, 0.46, flow));
	color = mix(color, vec3(1.0, 0.95, 0.80), smoothstep(0.60, 0.64, flow + facing * 0.18));
	ALBEDO = color * mix(0.95, 1.45, facing);
}
