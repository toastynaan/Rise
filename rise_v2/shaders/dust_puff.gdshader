// One puff of dust: a round, billowing shape in two flat tones that comes
// apart in holes as it ages. Used by DustClouds. COLOR.a is how much of it is
// left. INSTANCE_CUSTOM.x is the angle of the particle.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, diffuse_toon, specular_disabled;

#include "res://shaders/paint.gdshaderinc"

varying flat float seed;

void vertex() {
	mat4 turned_card = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	turned_card = turned_card * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * turned_card;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	seed = INSTANCE_CUSTOM.x;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) + seed;
	float lobes = abs(sin(a * 2.5)) * 0.14 + abs(sin(a * 1.5 + 1.0)) * 0.1;
	float holes = paint_noise(p * 3.2 + seed * 5.0) * 0.65 + paint_noise(p * 7.0 - seed * 3.0) * 0.35;
	float body = 0.72 + lobes - r - (1.0 - COLOR.a) * (0.25 + 1.1 * holes);
	float cover = hard(0.0, body);
	// The lower side of every billow is in shade.
	float shade = hard(0.12, 0.3 - p.y * 0.8 - r * 0.35 + (holes - 0.5) * 0.5);
	// A mist of blood stays dark and thick. Thin and sunlit, it turns orange.
	float most = max(COLOR.r, max(COLOR.g, COLOR.b));
	float pure = smoothstep(0.5, 0.9, 1.0 - min(COLOR.r, min(COLOR.g, COLOR.b)) / max(most, 0.001)) * step(0.08, most);
	ALBEDO = min(COLOR.rgb * mix(1.05, 1.75, shade), vec3(0.86, 0.87, 0.88) * mix(0.72, 1.0, shade)) * mix(1.0, 0.45, pure);
	vec2 q = p / max(r, 1.0);
	NORMAL = normalize(vec3(q.x, -q.y, sqrt(max(1.0 - dot(q, q), 0.05))));
	// Thin out near the camera.
	ALPHA = cover * mix(0.8, 1.0, pure) * smoothstep(1.5, 5.0, length(VERTEX));
}
