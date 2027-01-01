// The sky inside a gateway ring: slow arms of light that turn around a dark
// middle, with stars in them. Used by GatewayRing.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

#include "res://shaders/flat_noise.gdshaderinc"

uniform vec3 glow_color : source_color = vec3(1.0, 0.48, 0.18);
uniform vec3 deep_color : source_color = vec3(0.32, 0.05, 0.10);

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	if (far > 1.0) {
		discard;
	}
	float around = atan(at.y, at.x);
	float arms = flat_noise(vec2(cos(around + far * 2.0 - TIME * 0.2), sin(around + far * 2.0 - TIME * 0.2)) * (1.2 + far * 1.6) + 20.0);
	float swirl = 0.5 + 0.5 * sin(around * 3.0 + far * 7.5 - TIME * 0.7 + arms * 3.0);
	float tone = smoothstep(0.42, 0.46, swirl * 0.7 + arms * 0.4) * 0.5 + smoothstep(0.70, 0.74, swirl * 0.7 + arms * 0.4) * 0.5;
	vec3 color = mix(deep_color * 0.6, deep_color, tone);
	color = mix(color, glow_color, tone * smoothstep(0.10, 0.95, far) * 0.85);
	vec2 cell = floor(at * 13.0);
	vec2 stray = 0.5 * (vec2(flat_hash(cell + 2.0), flat_hash(cell + 6.0)) - 0.5);
	float star = step(0.86, flat_hash(cell)) * smoothstep(0.20, 0.06, length(fract(at * 13.0) - 0.5 - stray));
	color += vec3(1.0, 0.86, 0.7) * star * (0.5 + 0.5 * sin(TIME * 2.0 + flat_hash(cell + 4.0) * 30.0));
	color += glow_color * 0.8 * smoothstep(0.90, 1.0, far);
	ALBEDO = color;
	ALPHA = mix(0.90, 1.0, smoothstep(0.8, 1.0, far));
}
