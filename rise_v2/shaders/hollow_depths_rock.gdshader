// The giant rock of The Hollow Depths: the wall of the cavern, the pillars that
// hold its roof, and what hangs from it. Large flat planes in two dark tones,
// long lines that flow down them as if the stone had once run, and a thin cold
// edge where the light comes from behind. Glow-worms sit high up. It brings its
// own haze.
//
// Used by DepthsLook.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/forest_light.gdshaderinc"

uniform vec3 rock_color : source_color = vec3(0.10, 0.13, 0.17);
uniform vec3 dark_color : source_color = vec3(0.03, 0.04, 0.06);
uniform vec3 line_color : source_color = vec3(0.02, 0.03, 0.04);
uniform vec3 edge_color : source_color = vec3(0.20, 0.55, 0.62);
uniform float edge = 0.5;
uniform vec3 worm_color : source_color = vec3(0.45, 1.0, 0.92);
// 0 has none.
uniform float worms = 1.0;
uniform float worms_from = 20.0;
// Dark cracks: this one can break.
uniform float cracks = 0.0;

// The haze, the same as WorldWeather's. The top of everything goes into the dark
// under the roof, however near it is.
uniform vec3 haze_color : source_color = vec3(0.18, 0.55, 0.62);
uniform vec3 roof_color : source_color = vec3(0.02, 0.05, 0.08);
uniform vec2 haze_range = vec2(26.0, 260.0);
const vec2 ROOF = vec2(34.0, 82.0);

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// The distance to the nearest border between the cells of a rough net.
float net(vec2 p) {
	vec2 cell = floor(p);
	float first = 8.0;
	float second = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 other = cell + vec2(float(x), float(y));
			float gap = length(other + vec2(flat_hash(other), flat_hash(other + 31.7)) - p);
			second = min(max(gap, first), second);
			first = min(gap, first);
		}
	}
	return second - first;
}

void fragment() {
	float tone = clamp(0.5 + facing.y * 0.4 + 0.5 * (flat_hash(floor(facing.xz * 4.0 + 0.5)) - 0.5), 0.0, 1.0);
	vec3 color = mix(dark_color, rock_color, tone);
	float across = place.x * 0.31 + place.z * 0.27;
	float bend = flat_noise(vec2(across * 0.5, place.y * 0.045)) * 5.0;
	float flow = fract(across * 0.32 + bend * 0.42);
	color = mix(color, line_color, 0.7 * (1.0 - flat_step(0.035, abs(flow - 0.5))));
	color = mix(color, color * 0.80, flat_step(0.60, flat_noise(vec2(across * 0.7 + bend * 0.4, place.y * 0.07))));
	if (cracks > 0.0) {
		color = mix(color, line_color * 0.6, 1.0 - flat_step(0.05, net(vec2(across * 2.4, place.y * 0.6))));
	}
	// Its foot takes the colour of the ground, its top goes into the dark.
	color *= mix(1.0, 0.55, smoothstep(12.0, 60.0, place.y));
	ALBEDO = color;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = edge_color * edge * 0.16 * step(0.42, rim);
	if (worms > 0.0) {
		vec2 at = vec2(place.x + place.z * 0.6, place.y) * 1.1;
		vec2 cell = floor(at);
		float lucky = flat_hash(cell);
		vec2 off = fract(at) - 0.3 - 0.4 * vec2(flat_hash(cell + 3.0), flat_hash(cell + 7.0));
		float flock = flat_step(0.60, flat_noise(at * 0.09 + 30.0));
		float near = 1.0 - smoothstep(0.05, 0.09, length(off));
		EMISSION += worm_color * 1.5 * near * step(0.86, lucky) * flock * worms * smoothstep(worms_from, worms_from + 12.0, place.y) * (0.6 + 0.4 * sin(TIME + lucky * 90.0));
	}
	float high = smoothstep(ROOF.x, ROOF.y, place.y);
	float haze = pow(clamp((length(VERTEX) - haze_range.x) / (haze_range.y - haze_range.x), 0.0, 1.0), 0.9);
	FOG = vec4(mix(haze_color * 0.85, roof_color, smoothstep(6.0, 58.0, place.y)), max(haze, high));
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5;
}
