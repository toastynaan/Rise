shader_type spatial;
// The ring of light a Bastion leaves, on a flat square from -1 to 1. Only its
// line is bright. The floor inside stays visible. With `shade` it is the
// shadow of a keep that is about to fall.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.95, 0.64, 0.22);
uniform vec3 pale : source_color = vec3(1.0, 0.95, 0.78);
uniform float strength = 1.0;
uniform float radius = 4.0;
uniform float flare = 0.0;
uniform float shade = 0.0;

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	float reach = length(place);
	float turn = atan(place.x, -place.y) / 6.2832 + 0.5;
	float gap = 1.0 / radius;
	float line = 1.2 - abs(reach - 1.0 + gap * 0.17) / (gap * 0.13);
	// A battlement seen from above stands behind the line.
	float teeth = step(0.42, fract(turn * floor(radius * 6.0) + TIME * 0.05));
	float wall = (0.72 - abs(reach - 1.0 + gap * 0.46) / (gap * 0.26)) * teeth;
	float thin = (0.95 - abs(reach - 1.0 + gap * 0.8) / (gap * 0.045)) * 0.6;
	float heat = max(max(line, wall), thin) + flare * 0.3 * step(0.05, line);
	heat -= (1.0 - clamp(strength, 0.0, 1.0)) * 0.9;
	vec4 done = paint(heat, vec3(0.3, 0.16, 0.015), deep * 0.7, mix(deep, pale, 0.3), pale * 1.2);
	float inside = step(reach, 1.0 - gap * 0.2) * strength;
	float floor_light = inside * mix((0.05 + flare * 0.2) * (0.5 + reach), 0.55, shade);
	done += vec4(mix(deep, vec3(0.02, 0.012, 0.03), shade) * floor_light, floor_light) * (1.0 - done.a);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
