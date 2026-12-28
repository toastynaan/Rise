// One sweep of a blade, painted with one stroke of a wide brush: a white edge,
// a body of steel and a torn, dark inside. It is drawn along the arc and then
// comes apart from its tail. Used by BladeArc.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 ink : source_color = vec3(0.1, 0.14, 0.27);
uniform vec3 deep : source_color = vec3(0.35, 0.47, 0.75);
uniform vec3 mid : source_color = vec3(0.77, 0.85, 1.0);
uniform vec3 core : source_color = vec3(1.0);
// How far the sweep has come. 1 is all the way, then it comes apart until 1.75.
uniform float progress = 0.0;
// The angle of the whole arc, in radians, centred on the top of the quad.
uniform float sweep = 2.6;
// Width of the stroke at its middle, as a share of the radius.
uniform float thickness = 0.3;
uniform float fade = 1.0;
uniform float seed = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float reach = length(p);
	float along = (atan(p.x, -p.y) + sweep * 0.5) / sweep;
	float head = min(progress, 1.0);
	if (along < 0.0 || along > head) {
		discard;
	}
	// The bristles leave the inside of the stroke torn.
	float bristle = paint_noise(vec2(along * 3.0 + seed, reach * 60.0)) * 0.55 + paint_noise(vec2(along * 26.0, seed)) * 0.45;
	float belly = pow(max(sin(along * PI), 0.0), 0.75);
	float tip = smoothstep(0.0, 0.12, head - along + 0.02);
	float room = max(thickness * belly * (0.55 + 0.75 * bristle) * mix(0.35, 1.0, tip), 0.0005);
	float inward = (0.96 - reach) / room;
	float heat = clamp(min(inward * 11.0, 1.0 - inward), 0.0, 1.0) * 1.3;
	// Lines of moved air run along behind the edge.
	float line = 1.0 - abs(reach - 0.96 + thickness * belly * (1.25 + 0.3 * sin(seed * 7.0))) / (0.022 * belly + 0.0005);
	heat = max(heat, line * 0.5);
	float gone = max(progress - along - 0.35, 0.0);
	heat -= gone * (0.7 + 1.6 * bristle) + (1.0 - fade);
	vec4 done = paint(heat, ink, deep, mid, core * 1.2);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
