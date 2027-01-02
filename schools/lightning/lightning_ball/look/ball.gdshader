// A ball of trapped lightning: deep blue glass, dark in the middle, with a bright
// cyan rim. The white arcs on it are LiveArcs. It clears away in front of the
// camera. Used by BallLook.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/lightning/shared/electric.gdshaderinc"

// 0 to 1: how much life it has left.
uniform float charge = 1.0;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float edge = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float shown = smoothstep(1.0, 2.6, length(VERTEX)) * mix(0.35, 1.0, charge);
	float stir = electric_noise(local.xy * 3.0 + vec2(TIME * 1.3, local.z * 3.0 - TIME));
	vec3 glass = mix(vec3(0.0, 0.01, 0.06), vec3(0.0, 0.1, 0.5), smoothstep(0.0, 1.0, edge + (stir - 0.5) * 0.3));
	vec4 done = electric_over(vec4(0.0), glass, 0.95);
	// Light gathers toward the edge, and only a hair of it is bright.
	done = electric_over(done, vec3(0.01, 0.34, 1.0) * 1.2, pow(edge, 3.0) * 0.85);
	done = electric_over(done, vec3(0.4, 0.86, 1.0) * 1.6, pow(edge, 9.0) * 0.9);
	done *= shown;
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
