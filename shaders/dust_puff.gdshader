// One puff of dust: the smoke of the shared explosion, lit by the sun. Used by DustClouds. COLOR.a is how much of it is
// left. INSTANCE_CUSTOM.x is the angle of the particle.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;

#include "res://shaders/psx/sprites.gdshaderinc"

varying flat float seed;

void vertex() {
	mat4 turned_card = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	turned_card = turned_card * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * turned_card;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	seed = INSTANCE_CUSTOM.x;
}

void fragment() {
	vec4 seen = sprite(BLAST, sprite_mirror(UV, fract(seed)), 0.52 + (1.0 - COLOR.a) * 0.46);
	// A mist of blood stays dark and thick. Thin and sunlit, it turns orange.
	float most = max(COLOR.r, max(COLOR.g, COLOR.b));
	float pure = smoothstep(0.5, 0.9, 1.0 - min(COLOR.r, min(COLOR.g, COLOR.b)) / max(most, 0.001)) * step(0.08, most);
	ALBEDO = COLOR.rgb * (0.55 + 1.1 * seen.g) * mix(1.0, 0.45, pure);
	NORMAL = normalize(vec3((UV.x - 0.5) * 1.2, 0.35 - UV.y * 0.5, 1.0));
	// Thin out near the camera.
	ALPHA = clamp(seen.a * 1.2, 0.0, 1.0) * smoothstep(0.0, 0.35, COLOR.a) * mix(0.75, 0.95, pure) * smoothstep(1.5, 5.0, length(VERTEX));
}
