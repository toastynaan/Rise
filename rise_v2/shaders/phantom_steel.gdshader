// A sword made of light: clear in the middle, with a bright painted edge and
// a point of white. Used by SwordMesh for phantom swords.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 color : source_color = vec3(0.24, 0.42, 0.95);
uniform vec3 rim_color : source_color = vec3(0.88, 0.95, 1.0);

varying float along;
varying float across;

void vertex() {
	// The point lies at -0.85 and the pommel at 0.4. See SwordMesh.
	along = clamp((0.12 - VERTEX.z) / 0.97, 0.0, 1.0);
	across = clamp(abs(VERTEX.x) / 0.08, 0.0, 1.0);
}

void fragment() {
	float edge = hard(0.45, across);
	float line = hard(0.72, across);
	float run = hard(0.86, fract(along * 1.2 - TIME * 1.6));
	float tip = hard(0.8, along);
	vec3 paint_color = mix(color, mix(color, rim_color, 0.6), edge);
	paint_color = mix(paint_color, rim_color * 1.25, max(line, max(run, tip)));
	float alpha = mix(0.6, 0.97, max(edge, max(run, tip)));
	ALBEDO = paint_color * alpha;
	ALPHA = alpha;
	PREMUL_ALPHA_FACTOR = 1.0;
}
