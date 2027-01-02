// Water that is thrown out and up: the shared splash on a card that turns to the camera.
// See water_sheet.gd. Made for a grid: only its UVs are used.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/water/shared/water.gdshaderinc"
#include "res://shaders/psx/sprites.gdshaderinc"

// Radius of its foot, how far out its lip flies, its height, and a number of its own.
instance uniform vec4 shape = vec4(0.3, 1.2, 1.2, 0.0);
// 0 as it is thrown, 1 when it is gone.
instance uniform float life = 0.0;
instance uniform float dark = 0.0;

void vertex() {
	vec3 middle = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec2 size = vec2(shape.x + shape.y, max(shape.z, shape.y * 0.7)) * 1.25;
	// The ground does not cut off its foot.
	middle *= 1.0 - min(size.y * 0.5 / max(length(middle), 1.0), 0.4);
	MODELVIEW_MATRIX = mat4(1.0);
	VERTEX = middle + vec3((UV - vec2(0.5, 0.60)) * vec2(2.0, -2.0) * size, 0.0);
}

void fragment() {
	vec4 seen = sprite(SPLASH, sprite_mirror(UV, shape.w), 0.12 + life * 0.88);
	vec3 tone = mix(water_deep(dark), water_aqua(dark), seen.r);
	tone = mix(tone, water_pale(dark), smoothstep(0.55, 1.0, seen.r) * 0.7) + water_foam(dark) * seen.g * 0.7;
	float cover = step(0.35, seen.a) * mix(0.85, 0.55, life);
	ALBEDO = tone * cover;
	ALPHA = cover;
	PREMUL_ALPHA_FACTOR = 1.0;
}
