// Grass and flowers that are always around the camera. Each tuft has a fixed
// place inside a square, and the square repeats over the whole forest. None
// grows on paths or in the river, and it bends away from the player. Used by
// ForestGrowth.
shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled, skip_vertex_transform;

#include "res://shaders/river_line.gdshaderinc"
#include "res://shaders/ground_height.gdshaderinc"
#include "res://shaders/forest_light.gdshaderinc"
#include "res://shaders/meadow.gdshaderinc"

uniform sampler2D paths : filter_linear, repeat_disable;
uniform float map_size = 240.0;
uniform vec2 center = vec2(0.0);
uniform float square = 56.0;
// Where the player's feet are.
uniform vec3 walker = vec3(0.0, -100.0, 0.0);
// Tufts stand in groups. 0 lets them grow everywhere. Each plant has a
// pattern of its own.
uniform float grouping = 0.0;
uniform float group_size = 0.16;
uniform float pattern = 40.0;
// How much lighter the tip of a blade is than the meadow.
uniform float tip_light = 1.30;
// A flower has petals and a heart. Grass has the colour of the meadow.
uniform bool is_flower = false;
uniform vec3 petal_color : source_color = vec3(1.0);
uniform vec3 heart_color : source_color = vec3(0.66, 0.50, 0.20);

varying float up;
varying float shade;
varying float part;
varying vec3 meadow;

void vertex() {
	vec2 home = MODEL_MATRIX[3].xz;
	vec2 at = center + mod(home - center + square * 0.5, square) - square * 0.5;
	vec3 worn = textureLod(paths, at / map_size + 0.5, 0.0).rgb;
	float away = length(at - center) / (square * 0.5);
	float size = (1.0 - smoothstep(0.7, 1.0, away)) * (1.0 - smoothstep(0.15, 0.42, max(max(worn.r, worn.g * 0.8), worn.b)));
	size *= step(RIVER_HALF_WIDTH + 0.9, river_gap(at));
	size *= step(max(abs(at.x), abs(at.y)), 117.0);
	float here = ground_height(at);
	vec2 rise = vec2(ground_height(at + vec2(0.9, 0.0)), ground_height(at + vec2(0.0, 0.9))) - here;
	float steep = length(rise) / length(vec3(rise, 0.9));
	size *= 1.0 - smoothstep(BARE - 0.10, BARE, get_bareness(at, steep, get_ragged(at)));
	if (grouping > 0.0) {
		size *= smoothstep(grouping, grouping + 0.14, flat_noise(at * group_size + pattern));
	}
	// No blade right in front of the camera.
	size *= smoothstep(1.5, 4.0, length(at - CAMERA_POSITION_WORLD.xz));
	shade = fract(sin(dot(home, vec2(12.9, 78.2))) * 4375.5);
	up = UV.y;
	part = UV.x;
	meadow = get_meadow(at);
	vec3 local = mat3(MODEL_MATRIX) * VERTEX * size * mix(0.65, 1.3, shade);
	vec3 foot = vec3(at.x, here, at.y);
	float gust = 0.6 + 0.8 * flat_noise(at * 0.06 - vec2(TIME * 0.55, TIME * 0.2));
	local.xz += vec2(0.30, 0.16) * gust * sin(TIME * 1.7 + at.x * 0.4 + at.y * 0.3) * local.y * up;
	// It gives way to the player.
	vec2 off = at - walker.xz;
	float near = (1.0 - smoothstep(0.35, 1.25, length(off))) * (1.0 - smoothstep(0.4, 1.2, abs(foot.y - walker.y)));
	local.xz += normalize(off + vec2(0.001)) * near * local.y * 1.1;
	local.y *= 1.0 - 0.72 * near;
	VERTEX = (VIEW_MATRIX * vec4(foot + local, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	// Dark at the root, and some blades are dry.
	vec3 color = mix(meadow, meadow * vec3(1.35, 1.12, 0.72), step(0.72, shade) * 0.8) * mix(0.50, tip_light * mix(0.86, 1.14, fract(shade * 7.0)), up);
	if (is_flower && part > 0.25) {
		color = mix(petal_color * mix(0.62, 1.0, shade), heart_color, step(0.75, part));
	}
	ALBEDO = color;
	ROUGHNESS = 1.0;
	// Both sides of a blade are lit alike.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	sun_share = 1.0;
	light_wobble = 0.5;
}
