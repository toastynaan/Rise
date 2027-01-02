// For marks that are projected onto whatever lies there, so that they follow hills and
// grass: water, frozen ground. The mesh is a box. Its node must not be scaled.
// render_mode cull_front, depth_test_disabled

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;

// Legs and rocks above this height stay clean, in meters.
const float STANDS_OVER = 0.3;

// The place under a pixel in meters, as the box sees it. Its y is the height.
vec3 get_spot(vec2 at, mat4 from_screen, mat4 to_world, mat4 box, out vec3 world) {
	float depth = texture(depth_texture, at).r;
	vec4 seen = from_screen * vec4(at * 2.0 - 1.0, depth, 1.0);
	world = (to_world * vec4(seen.xyz / seen.w, 1.0)).xyz;
	return transpose(mat3(box)) * (world - box[3].xyz);
}

bool is_on_ground(vec3 spot, vec3 world, float deep) {
	vec3 facing = normalize(cross(dFdx(world), dFdy(world)));
	return abs(spot.y) < deep && (abs(spot.y) < STANDS_OVER || abs(facing.y) > 0.55);
}
