shader_type spatial;
// Graybox material: a flat color with a world-space grid.
// The grid is 1 cell = cell_size meters, so it doubles as a scale reference
// and makes movement speed easy to read. This is a prototyping shader, not
// the final toon/cel look.

uniform vec3 base_color : source_color = vec3(0.12, 0.17, 0.22);
uniform vec3 line_color : source_color = vec3(0.2, 0.32, 0.36);
uniform float cell_size = 1.0;
uniform float line_width = 0.02;
uniform float roughness : hint_range(0.0, 1.0) = 0.9;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Pick the two world axes that lie along this face.
	vec3 facing = abs(world_normal);
	vec2 grid_uv = world_position.xy;
	if (facing.y >= facing.x && facing.y >= facing.z) {
		grid_uv = world_position.xz;
	} else if (facing.x >= facing.z) {
		grid_uv = world_position.zy;
	}

	// Distance in meters from this pixel to the nearest grid line.
	vec2 cell = grid_uv / cell_size;
	vec2 distance_to_line = abs(fract(cell - 0.5) - 0.5) * cell_size;
	vec2 pixel_size = fwidth(grid_uv);
	vec2 line = 1.0 - smoothstep(vec2(line_width), vec2(line_width) + pixel_size * 1.5, distance_to_line);
	float grid = max(line.x, line.y);

	ALBEDO = mix(base_color, line_color, grid);
	ROUGHNESS = roughness;
}
