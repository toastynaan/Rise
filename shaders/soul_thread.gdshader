// A thread of soul or a chain between two points, on a strip that turns to
// the camera. The strip runs from y = 0 to y = 1. Used by SoulThreads.
// INSTANCE_CUSTOM  x = seed, y = strength, z = half its width in meters,
//                  w = 0 for a thread, 1 for a chain. Its length is the
//                  length of the Y axis
shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.22, 0.72, 0.55);
uniform vec3 pale : source_color = vec3(0.9, 1.0, 0.95);
uniform vec3 iron : source_color = vec3(0.5, 0.78, 0.7);

varying flat vec4 custom;
varying flat float reach;
varying vec2 place;

void vertex() {
	custom = INSTANCE_CUSTOM;
	vec3 along = MODEL_MATRIX[1].xyz;
	reach = length(along);
	place = vec2(sign(UV.x - 0.5), UV.y);
	vec3 spot = MODEL_MATRIX[3].xyz + along * UV.y;
	vec3 side = normalize(cross(along, spot - CAMERA_POSITION_WORLD) + vec3(0.00001));
	float bow = sin(UV.y * PI);
	if (custom.w > 0.5) {
		// Iron hangs through.
		spot.y -= bow * min(reach * 0.05, 0.16);
	} else {
		spot += side * bow * sin(UV.y * 9.0 - TIME * 7.0 + custom.x * 30.0) * 0.09;
		spot.y += bow * min(reach * 0.09, 0.5) + bow * 0.1 * sin(TIME * 5.0 + custom.x * 19.0 + UV.y * 5.0);
	}
	VERTEX = spot + side * place.x * custom.z;
}

void fragment() {
	float across = abs(place.x);
	vec4 done;
	if (custom.w > 0.5) {
		// Links, seen flat and edge on in turn.
		float run = place.y * reach / (custom.z * 3.2);
		float cell = fract(run) * 2.0 - 1.0;
		float is_flat = step(0.5, fract(run * 0.5));
		float ring = length(vec2(across * 1.25, cell * 0.86));
		float edge_on = min(1.0 - across / 0.4, (1.0 - abs(cell)) * 3.0);
		float flat_link = 1.0 - abs(ring - 0.74) / 0.3;
		float pulse = pow(0.5 + 0.5 * sin(place.y * reach * 1.6 - TIME * 9.0), 6.0);
		float heat = mix(edge_on, flat_link, is_flat) * (0.8 + 0.45 * pulse) - (1.0 - custom.y) * 0.8;
		done = paint(heat, deep * 0.1, deep * 0.55, iron, pale * 1.15);
	} else {
		// What is drained runs to the player, who is at y = 0.
		float bead = pow(0.5 + 0.5 * sin(place.y * reach * 2.4 + TIME * 14.0 + custom.x * 9.0), 5.0);
		float heat = 1.0 - across / (0.45 + 0.55 * bead) + bead * 0.3 - (1.0 - custom.y) * 0.8;
		done = paint(heat, deep * 0.1, deep * 0.55, mix(deep, pale, 0.4), pale * 1.2);
	}
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
