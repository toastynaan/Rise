// The dome of the Lightning Aura: clear in the middle, with a thin blue rim. It
// clears away in front of the camera, so it never stands in the view.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/lightning/shared/electric.gdshaderinc"

uniform float strength : hint_range(0.0, 1.0) = 1.0;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 5.0);
	float low = smoothstep(0.35, 0.0, local.y) * 0.1;
	float shimmer = 0.8 + 0.2 * electric_noise(local.xz * 4.0 + TIME * 1.5);
	float shown = strength * smoothstep(1.5, 4.5, length(VERTEX));
	vec4 done = electric_over(vec4(0.0), ELECTRIC_DEEP, clamp(rim * 0.32 + low, 0.0, 0.4) * shimmer);
	done = electric_over(done, ELECTRIC_MID * 1.4, rim * rim * 0.75);
	done *= shown;
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
