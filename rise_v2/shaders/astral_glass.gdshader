// The bridges of the Astral Sanctum: dark glass that holds a map of stars,
// with a line of light along both edges. It takes shadows, so that a player
// who jumps sees where they will land. UV.x goes from -1 to 1 across the way,
// UV.y is meters along it, UV2.x is half the width. Used by SkyBridges.
shader_type spatial;
render_mode specular_disabled, cull_disabled, depth_draw_opaque;

#include "res://shaders/forest_light.gdshaderinc"

uniform vec3 glass_color : source_color = vec3(0.11, 0.11, 0.26);
uniform vec3 cloud_color : source_color = vec3(0.24, 0.17, 0.40);
uniform vec3 line_color : source_color = vec3(0.45, 0.88, 1.0);
uniform vec3 edge_color : source_color = vec3(0.62, 0.92, 1.0);

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 get_star(vec2 cell) {
	return cell + 0.18 + 0.64 * vec2(flat_hash(cell), flat_hash(cell + 31.7));
}

float get_line(vec2 at, vec2 a, vec2 b, float width, float pixel) {
	vec2 way = b - a;
	float along = clamp(dot(at - a, way) / dot(way, way), 0.0, 1.0);
	return 1.0 - smoothstep(width, width + pixel, length(at - a - way * along));
}

void fragment() {
	vec2 at = place.xz * 0.34;
	vec2 cell = floor(at);
	// Its own pixel size: the numbers below jump from cell to cell.
	float pixel = max(fwidth(at.x), fwidth(at.y)) + 0.0001;
	float lines = 0.0;
	float dots = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 own = cell + vec2(float(x), float(y));
			vec2 star = get_star(own);
			dots = max(dots, get_line(at, star, star + 0.0001, 0.045 + 0.04 * flat_hash(own + 3.0), pixel));
			// Each star reaches for one neighbour, or for none.
			float pick = flat_hash(own + 11.0);
			vec2 next = own + mix(vec2(1.0, 0.0), vec2(0.0, 1.0), step(0.5, pick));
			if (pick > 0.15) {
				lines = max(lines, get_line(at, star, get_star(next), 0.012, pixel));
			}
		}
	}
	float meters = (1.0 - abs(UV.x)) * UV2.x;
	float edge = 1.0 - flat_step(0.13, meters);
	float inner = (1.0 - flat_step(0.045, abs(meters - 0.42)));
	float flow = 0.72 + 0.28 * sin(UV.y * 0.8 - TIME * 2.2);
	// What is deep in the glass moves with the eye.
	vec3 eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec2 deep = place.xz - eye.xz / max(abs(eye.y), 0.22) * 1.6;
	float cloud = flat_noise(deep * 0.16 + 4.0) * 0.7 + flat_noise(deep * 0.55) * 0.3;
	vec2 dust = deep * 1.7;
	float dust_own = flat_hash(floor(dust) + 17.0);
	vec2 dust_at = fract(dust) - 0.3 - 0.4 * vec2(dust_own, flat_hash(floor(dust) + 5.0));
	float dust_pixel = max(fwidth(deep.x), fwidth(deep.y)) * 1.7;
	float sparks = step(0.62, dust_own) * (1.0 - smoothstep(0.05, 0.05 + dust_pixel, length(dust_at))) * (0.6 + 0.4 * sin(TIME * 2.0 + dust_own * 60.0));
	sparks *= 1.0 - smoothstep(0.2, 0.7, dust_pixel);
	vec3 color = mix(glass_color, cloud_color, 0.5 * flat_step(0.48, cloud) + 0.5 * flat_step(0.62, cloud));
	// Low over the glass one sees more of the sky in it.
	color = mix(color, cloud_color * 1.25, 0.5 * flat_step(0.72, 1.0 - abs(dot(NORMAL, VIEW))));
	ALBEDO = color;
	EMISSION = color * 0.35 + line_color * sparks * 0.5 + line_color * (lines * 0.32 + dots * 0.85) + edge_color * (edge * 1.05 * flow + inner * 0.22);
	ALPHA = mix(0.80, 1.0, max(edge, dots));
	ROUGHNESS = 1.0;
	sun_share = 0.8;
	light_wobble = 0.5;
}
