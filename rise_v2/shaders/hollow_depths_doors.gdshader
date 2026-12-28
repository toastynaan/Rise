// The two giant bronze doors at the end of The Hollow Depths. Flat bronze in
// two tones, lit from their foot by the fires beside them, with rings and
// panels beaten into them. The light behind them comes through every seam. They
// can be seen across the whole cavern, so the haze takes only a part of them.
// Used by BronzeDoors.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

#include "res://shaders/flat_noise.gdshaderinc"

uniform vec3 bronze_color : source_color = vec3(0.62, 0.34, 0.16);
uniform vec3 dark_color : source_color = vec3(0.10, 0.06, 0.06);
uniform vec3 green_color : source_color = vec3(0.14, 0.32, 0.30);
uniform vec3 fire_color : source_color = vec3(1.0, 0.62, 0.24);
uniform vec3 mist_color : source_color = vec3(0.18, 0.55, 0.62);
// The size of one door, in meters.
uniform vec2 size = vec2(13.0, 44.0);
// How much light stands behind the seams: 0.4 while shut, 1.0 when opening.
uniform float awake = 0.4;

varying vec3 own_place;
varying vec3 own_facing;
varying float away;

void vertex() {
	own_place = VERTEX;
	own_facing = NORMAL;
	away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

float edge_of(float value, float at, float width) {
	float soft = max(fwidth(value), 0.001);
	return smoothstep(width + soft, width, abs(value - at));
}

void fragment() {
	// x runs from the seam, y from the foot.
	vec2 at = vec2(own_place.x, own_place.y);
	float lit = 1.0 - smoothstep(0.0, 1.0, at.y / (size.y * 0.92) + 0.10 * (flat_noise(at * 0.5) - 0.5));
	vec3 color = mix(dark_color * 1.4, bronze_color, step(0.30, lit) * 0.55 + step(0.62, lit) * 0.45);
	// Old bronze has turned green in runs from its upper edges.
	float run = flat_noise(vec2(at.x * 1.3, at.y * 0.12) + 5.0) * 0.7 + 0.3 * flat_noise(at * 0.8);
	color = mix(color, mix(green_color * 0.5, green_color, lit), step(0.60, run) * 0.75);

	// Panels, and rivets along their borders.
	vec2 panel = vec2(abs(at.x) / size.x * 2.0, at.y / size.y * 5.0);
	vec2 inside = min(fract(panel), 1.0 - fract(panel)) * vec2(size.x / 2.0, size.y / 5.0);
	float border = step(min(inside.x, inside.y), 0.42);
	color = mix(color, color * 1.35 + 0.02, border);
	float groove = step(abs(min(inside.x, inside.y) - 0.50), 0.09);
	color = mix(color, dark_color, groove * 0.85);

	// A great ring across both doors, an eye in its middle.
	vec2 middle = at - vec2(0.0, size.y * 0.56);
	float out_there = length(middle);
	float rings = max(edge_of(out_there, 9.6, 0.42), max(edge_of(out_there, 7.6, 0.18), edge_of(out_there, 3.0, 0.32)));
	float turn = atan(middle.y, middle.x) / 6.28318 * 16.0;
	float ray = step(abs(fract(turn) - 0.5), 0.10) * step(3.5, out_there) * step(out_there, 7.2);
	float eye = step(length(middle * vec2(0.62, 1.4)), 1.5);
	float marks = clamp(rings + ray + eye, 0.0, 1.0);
	float beat = 0.88 + 0.12 * sin(TIME * 0.9);
	color = mix(color, fire_color * (0.55 + 0.9 * awake) * beat, marks);

	float seam = step(abs(at.x), 0.20 + 0.10 * awake);
	color = mix(color, vec3(1.0, 0.86, 0.52) * (1.0 + awake), seam);
	float side = step(0.5, abs(normalize(own_facing).z));
	color = mix(dark_color * 1.2, color, side);
	ALBEDO = mix(color, mist_color * 0.5, clamp((away - 50.0) / 520.0, 0.0, 0.26) * (1.0 - 0.7 * max(marks, seam)));
}
