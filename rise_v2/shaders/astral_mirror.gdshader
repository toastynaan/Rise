// A mirror that shows a sky which is not there: clouds of light and stars,
// found by the way a glance bounces off it, so that they slide as one walks
// past. Used by StarMirror.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/flat_noise.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.10, 0.12, 0.34);
uniform vec3 cloud_color : source_color = vec3(0.36, 0.52, 0.86);
uniform vec3 pale_color : source_color = vec3(0.74, 0.86, 1.0);

void fragment() {
	vec3 bounce = reflect(-VIEW, NORMAL);
	vec3 way = normalize((INV_VIEW_MATRIX * vec4(bounce, 0.0)).xyz);
	vec2 at = vec2(atan(way.z, way.x) * 2.6, way.y * 3.4);
	float cloud = flat_noise(at * 1.6 + 3.0) * 0.6 + flat_noise(at * 3.7 + TIME * 0.05) * 0.4;
	vec3 color = mix(deep_color, cloud_color, smoothstep(0.44, 0.48, cloud) * 0.6);
	color = mix(color, pale_color, smoothstep(0.66, 0.70, cloud) * 0.55);
	vec2 net = at * 9.0;
	float star = step(0.84, flat_hash(floor(net))) * smoothstep(0.24, 0.08, length(fract(net) - 0.5));
	color += vec3(1.0, 0.95, 0.85) * star;
	// Two broad streaks, as painters show glass.
	float streak = fract((UV.x + UV.y * 0.8) * 0.8 + way.x * 0.8);
	color = mix(color, pale_color, 0.30 * step(0.42, streak) * step(streak, 0.60) + 0.22 * step(0.66, streak) * step(streak, 0.70));
	ALBEDO = color * 0.92;
}
