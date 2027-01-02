// Short arcs that crawl over something: the ball, the dome, a body. The mesh
// comes from arc_shapes.gd. Each line is turned to the camera here.
// VERTEX  a point on the line    NORMAL  which way the line runs
// UV      x = side of the line (-1 or 1), y = how thick it is there
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled;

#include "res://schools/lightning/shared/electric.gdshaderinc"

// 1 to 0 as the arcs die.
instance uniform float light = 1.0;
// Half the width of the glow in meters, where UV.y is 1.
instance uniform float thickness = 0.1;
// How wide its white part is, as a share of that.
instance uniform float core = 0.1;

varying float across;
varying float shown;

void vertex() {
	vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 way = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 eye = CAMERA_POSITION_WORLD - place;
	float away = length(eye);
	float width = clamp(thickness * UV.y, away * 0.0075 * smoothstep(0.0, 0.3, UV.y), away * 0.04);
	place += normalize(cross(way, eye) + vec3(0.00001)) * UV.x * width;
	across = UV.x;
	// Nothing may fill the screen.
	shown = smoothstep(0.8, 2.6, away);
	VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec4 done = electric_strand(abs(across), light, ELECTRIC_MID, core) * shown;
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
