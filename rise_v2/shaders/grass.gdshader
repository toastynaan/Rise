// Grass and flowers that are always around the camera. Each tuft has a fixed
// place inside a square, and the square repeats over the whole forest. None
// grows on paths or in the river. Used by ForestAir.
shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled, skip_vertex_transform;

#include "res://shaders/river_line.gdshaderinc"
#include "res://shaders/ground_height.gdshaderinc"
#include "res://shaders/forest_light.gdshaderinc"

uniform sampler2D paths : filter_linear, repeat_disable;
uniform float map_size = 240.0;
uniform vec2 center = vec2(0.0);
uniform float square = 56.0;
uniform vec3 root_color : source_color = vec3(0.07, 0.14, 0.17);
uniform vec3 tip_color : source_color = vec3(0.14, 0.38, 0.38);
// Tufts stand in groups. 0 lets them grow everywhere.
uniform float grouping = 0.42;
// How brightly the tips shine by themselves. Only flowers do.
uniform float shine = 0.0;

varying float up;
varying float shade;

void vertex() {
	vec2 home = MODEL_MATRIX[3].xz;
	vec2 at = center + mod(home - center + square * 0.5, square) - square * 0.5;
	vec3 worn = textureLod(paths, at / map_size + 0.5, 0.0).rgb;
	float away = length(at - center) / (square * 0.5);
	float size = (1.0 - smoothstep(0.7, 1.0, away)) * (1.0 - smoothstep(0.15, 0.5, max(max(worn.r, worn.g), worn.b)));
	size *= step(RIVER_HALF_WIDTH + 0.4, river_gap(at));
	size *= step(max(abs(at.x), abs(at.y)), 117.0);
	size *= smoothstep(grouping, grouping + 0.18, flat_noise(at * 0.16 + 40.0));
	// No blade right in front of the camera.
	size *= smoothstep(1.5, 4.0, length(at - CAMERA_POSITION_WORLD.xz));
	shade = fract(sin(dot(home, vec2(12.9, 78.2))) * 4375.5);
	up = UV.y;
	vec3 local = mat3(MODEL_MATRIX) * VERTEX * size * mix(0.65, 1.3, shade);
	local.xz += vec2(0.13, 0.07) * sin(TIME * 1.7 + at.x * 0.4 + at.y * 0.3) * up * up;
	VERTEX = (VIEW_MATRIX * vec4(vec3(at.x, ground_height(at), at.y) + local, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec3 color = mix(root_color, tip_color * mix(0.75, 1.15, shade), smoothstep(0.1, 0.9, up));
	ALBEDO = color;
	EMISSION = color * shine * step(0.8, up);
	ROUGHNESS = 1.0;
	moon_share = 0.8;
	light_wobble = 0.5;
}
