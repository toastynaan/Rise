// Things right in front of the camera fade, so that they never hide the
// fight. They fade in an even pattern of 4 x 4 pixels: random dots would look
// like noise.

// True for a pixel to leave out. `range` holds the distance at which a thing
// is gone and the one at which it is whole.
bool is_too_near(float away, vec2 range, vec2 pixel) {
	ivec2 p = ivec2(pixel) % 4;
	int a = p.x ^ p.y;
	int value = ((a & 1) << 3) | ((p.y & 1) << 2) | (a & 2) | ((p.y & 2) >> 1);
	return smoothstep(range.x, range.y, away) < (float(value) + 0.5) / 16.0;
}
