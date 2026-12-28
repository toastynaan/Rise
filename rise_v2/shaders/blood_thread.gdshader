shader_type spatial;
// The red threads of Bloodbound, on a cylinder 1 m long that is stretched
// from the player (its lower end) to a summon. A slack thread sags and is
// thin and dark. One that bears a blow is pulled tight, and a bead of blood
// runs along it to the summon.
//
// Per thread: INSTANCE_CUSTOM x = strain (1 just struck, 0 slack), y = how
//             far it sags in meters, z = its phase, w = opacity.
// Used by BloodThreads.
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, fog_disabled, cull_back, world_vertex_coords;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.24, 0.0, 0.008);
uniform vec3 bright : source_color = vec3(0.95, 0.05, 0.05);

varying flat float strain;
varying flat float opacity;
varying float along;

void vertex() {
	// The side of a cylinder takes the upper half of the texture.
	along = 1.0 - clamp(UV.y * 2.0, 0.0, 1.0);
	strain = INSTANCE_CUSTOM.x;
	opacity = INSTANCE_CUSTOM.w;
	float hang = sin(along * PI);
	VERTEX.y -= hang * INSTANCE_CUSTOM.y * (1.0 - strain);
	VERTEX.x += hang * 0.06 * sin(TIME * 2.0 + INSTANCE_CUSTOM.z + along * 5.0) * (1.0 - strain);
}

void fragment() {
	float bead = 1.0 - smoothstep(0.0, 0.16, abs(along - (1.0 - strain) * 1.3));
	float lit = clamp(strain * 0.55 + bead * step(0.01, strain), 0.0, 1.0);
	float ends = smoothstep(0.0, 0.08, along) * smoothstep(1.0, 0.93, along);
	float core = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float heat = (core * 0.8 + lit * 0.45) * clamp(opacity * 1.6 + lit * 0.7, 0.0, 1.0) * ends;
	vec4 done = paint(heat, deep * 0.25, deep * 1.6, bright * vec3(0.8, 0.6, 0.6), vec3(1.0, 0.5, 0.42) * 1.1);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
