// The height of sloping ground, from the picture GroundHeights makes. The
// heights sit on the corners of the grid, so the picture is one point wider
// than the map.
uniform sampler2D ground_heights : filter_linear, repeat_disable;
const float GROUND_POINTS = 161.0;
const float GROUND_CELL = 1.5;

float ground_height(vec2 at) {
	return textureLod(ground_heights, (at / GROUND_CELL + (GROUND_POINTS - 1.0) * 0.5 + 0.5) / GROUND_POINTS, 0.0).r;
}
