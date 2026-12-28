// A tall shelf of marble full of books. The mesh is one box: the boards, the
// books and the dark between them are painted on its two broad sides. Used by
// LibraryPiece.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/forest_light.gdshaderinc"

uniform vec3 frame_color : source_color = vec3(0.60, 0.55, 0.62);
uniform vec3 dark_color : source_color = vec3(0.10, 0.08, 0.20);
uniform vec3 gold_color : source_color = vec3(0.78, 0.55, 0.26);
// Half the width, and the height.
uniform vec2 size = vec2(2.1, 4.6);

varying vec3 own;
varying vec3 side;

void vertex() {
	// The box has its middle at the origin.
	own = VERTEX + vec3(0.0, size.y * 0.5, 0.0);
	side = abs(NORMAL);
}

void fragment() {
	vec3 color = frame_color * mix(0.72, 1.0, side.y);
	if (side.z > 0.5 && own.y > 0.25 && own.y < size.y - 0.35 && abs(own.x) < size.x - 0.22) {
		float board = own.y / 0.78 + 0.25;
		float row = floor(board);
		float high = fract(board);
		float spot = own.x / 0.155 + flat_hash(vec2(row, 3.0)) * 9.0;
		float book = floor(spot);
		float lucky = flat_hash(vec2(book, row));
		float tall = 0.56 + 0.30 * flat_hash(vec2(book, row + 40.0));
		color = dark_color;
		if (high < tall && lucky > 0.13) {
			vec3 first = mix(vec3(0.46, 0.20, 0.34), vec3(0.22, 0.30, 0.55), step(0.42, lucky));
			color = mix(first, vec3(0.55, 0.48, 0.44), step(0.80, lucky));
			color *= mix(0.62, 1.08, smoothstep(0.02, 0.22, fract(spot)) * smoothstep(0.98, 0.86, fract(spot)));
			color = mix(color, gold_color, step(0.5, flat_hash(vec2(book, row + 9.0))) * step(abs(high - tall * 0.78), 0.028));
		}
		if (high > 0.90) {
			color = frame_color * 0.86;
		}
	}
	ALBEDO = color;
	EMISSION = color * 0.10;
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5;
}
