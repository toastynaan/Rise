// Grass that is always around the camera. Each tuft has a fixed place inside
// a square, and the square repeats over the whole forest. None grows on
// paths or in the river. Used by ForestAir.
shader_type spatial;
render_mode cull_disabled, shadows_disabled;

#include "res://shaders/river_line.gdshaderinc"
#include "res://shaders/ground_height.gdshaderinc"

uniform sampler2D paths : filter_linear, repeat_disable;
uniform float map_size = 240.0;
uniform vec2 center = vec2(0.0);
uniform float square = 56.0;
uniform vec3 root_color : source_color = vec3(0.07, 0.12, 0.055);
uniform vec3 tip_color : source_color = vec3(0.25, 0.4, 0.16);

varying float up;
varying float shade;

void vertex() {
	vec2 home = MODEL_MATRIX[3].xz;
	vec2 at = center + mod(home - center + square * 0.5, square) - square * 0.5;
	vec2 worn = textureLod(paths, at / map_size + 0.5, 0.0).rg;
	float away = length(at - center) / (square * 0.5);
	float size = (1.0 - smoothstep(0.7, 1.0, away)) * (1.0 - smoothstep(0.15, 0.5, max(worn.r, worn.g)));
	size *= step(RIVER_HALF_WIDTH + 0.4, river_gap(at));
	size *= step(max(abs(at.x), abs(at.y)), 117.0);
	shade = fract(sin(dot(home, vec2(12.9, 78.2))) * 4375.5);
	up = VERTEX.y / 0.62;
	vec3 local = mat3(MODEL_MATRIX) * VERTEX * size * mix(0.6, 1.25, shade);
	local.xz += vec2(0.13, 0.07) * sin(TIME * 1.7 + at.x * 0.4 + at.y * 0.3) * up * up;
	VERTEX = (VIEW_MATRIX * vec4(vec3(at.x, ground_height(at), at.y) + local, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	ALBEDO = mix(root_color, tip_color * mix(0.6, 1.2, shade), up);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
