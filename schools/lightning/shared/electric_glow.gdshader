// A short flash where lightning lands. Used by electric_glows.gd.
// INSTANCE_CUSTOM  x = when it began, y = how long it lasts, z = a number of its
//                  own, w = 1 if it lies on the ground
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled;

#include "res://schools/lightning/shared/electric.gdshaderinc"

uniform float now = 0.0;

varying float light;
varying flat float luck;

void vertex() {
	float age = (now - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.y, 0.001);
	light = clamp(1.0 - age, 0.0, 1.0);
	light *= light;
	luck = INSTANCE_CUSTOM.z;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (INSTANCE_CUSTOM.w < 0.5) {
		vec3 middle = MODEL_MATRIX[3].xyz;
		vec3 eye = CAMERA_POSITION_WORLD - middle;
		// In front of the body it hits, or half of it is lost inside.
		middle += normalize(eye) * min(0.5, length(eye) * 0.3);
		place = middle + (INV_VIEW_MATRIX[0].xyz * VERTEX.x - INV_VIEW_MATRIX[1].xyz * VERTEX.z) * size;
	}
	light *= smoothstep(1.0, 4.0, distance(CAMERA_POSITION_WORLD, place));
	if (age < 0.0 || age >= 1.0) {
		place = vec3(0.0, -1000.0, 0.0);
	}
	VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 out_by = UV * 2.0 - 1.0;
	float reach = length(out_by);
	float angle = atan(out_by.y, out_by.x);
	// Soft light with a small white heart. Faint streaks keep it from being a disc.
	float rays = electric_noise(vec2(angle * 4.0, luck * 40.0)) * 0.6 + electric_noise(vec2(angle * 13.0, luck * 90.0)) * 0.4;
	float fall = clamp(1.0 - reach, 0.0, 1.0) * light;
	vec4 done = electric_over(vec4(0.0), ELECTRIC_DEEP * 1.1, pow(fall, 1.8) * mix(0.35, 0.7, rays));
	done = electric_over(done, ELECTRIC_MID * 1.5, pow(fall, 4.0) * 0.85);
	done = electric_over(done, ELECTRIC_CORE * 2.2, exp(-reach * reach / (0.02 * light + 0.001)) * light);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
