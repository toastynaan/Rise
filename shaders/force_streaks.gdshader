shader_type spatial;
// Streaks of air that spiral into a well, on a flat square from -1 to 1.
// Used by WellSwirl.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.455, 0.518, 1.0, 1.0);
uniform float opacity = 1.0;
uniform float speed = 0.9;

float hash(float n) {
	return fract(sin(n * 91.7) * 4375.5);
}

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	float reach = length(place);
	// The lanes curl tighter toward the middle.
	float turn = atan(place.y, place.x) / TAU + 0.5 + 0.22 / (reach + 0.25) + TIME * 0.12;
	float lanes = turn * 40.0;
	float lane = mod(floor(lanes), 40.0);
	float across = abs(fract(lanes) - 0.5) * 2.0;
	float along = fract(reach * 1.3 + TIME * speed * (0.6 + 0.8 * hash(lane)) + hash(lane + 3.0));
	// Brush strokes with a thick head that runs in and a thin tail.
	float width = smoothstep(0.35, 0.97, along) * smoothstep(1.0, 0.97, along);
	float heat = (1.0 - across / max(width, 0.001)) * step(0.4, hash(lane + 11.0));
	heat *= smoothstep(1.0, 0.8, reach) * smoothstep(0.06, 0.26, reach);
	heat -= (1.0 - opacity) * 0.8;
	vec4 done = paint(heat * 0.95, tint.rgb * 0.12, tint.rgb * 0.45, tint.rgb, vec3(0.91, 0.94, 1.0));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
