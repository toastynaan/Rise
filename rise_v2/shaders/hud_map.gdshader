// The ground on the small map, as flat planes: where one can walk, and where
// the water is. Walls and cliffs are left out, so the ink of the map shows.
// Reads the arrays of the NavGrid as they are, one byte per cell, 0 or 1. See
// HudMapGround.
shader_type canvas_item;

uniform sampler2D walkable : filter_linear, repeat_disable;
uniform sampler2D water : filter_linear, repeat_disable;
// The NavGrid calls a cliff water too, so that nobody walks into it. Only what
// lies lower than this is drawn as water.
uniform sampler2D heights : filter_linear, repeat_disable;
uniform float water_below = -1.0;
uniform vec4 ground_color : source_color = vec4(0.235, 0.345, 0.43, 1.0);
uniform vec4 water_color : source_color = vec4(0.27, 0.62, 0.74, 1.0);
// The share of open ground around a spot that makes it ground. A lone tree
// leaves 0.89 and is ignored. A wall one cell thick leaves 0.67 and stays.
const float ENOUGH = 0.78;

// Around `uv`, how many of nine cells are 1. A byte of 1 reads as 1/255.
float share_of(sampler2D cells, vec2 uv, vec2 cell) {
	float sum = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			sum += texture(cells, uv + vec2(float(x), float(y)) * cell).r;
		}
	}
	return clamp(sum * 255.0 / 9.0, 0.0, 1.0);
}

// The same for water that lies deep enough.
float share_of_water(vec2 uv, vec2 cell) {
	float sum = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 spot = uv + vec2(float(x), float(y)) * cell;
			sum += texture(water, spot).r * step(texture(heights, spot).r, water_below);
		}
	}
	return clamp(sum * 255.0 / 9.0, 0.0, 1.0);
}

void fragment() {
	float wet = share_of_water(UV, TEXTURE_PIXEL_SIZE);
	float open = share_of(walkable, UV, TEXTURE_PIXEL_SIZE) + wet;
	// Hard edges, one pixel soft.
	float soft = max(fwidth(open), 0.001);
	vec4 color = ground_color;
	color.a *= smoothstep(ENOUGH - soft, ENOUGH + soft, open);
	float wet_soft = max(fwidth(wet), 0.001);
	COLOR = mix(color, water_color, smoothstep(0.5 - wet_soft, 0.5 + wet_soft, wet));
}
