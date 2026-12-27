// Where the river runs. The same line is in scripts/forest/river_line.gd.
// Change both together.
float river_gap(vec2 at) {
	return abs(at.y - (6.0 + 8.0 * sin(at.x / 34.0)));
}
const float RIVER_HALF_WIDTH = 5.2;
