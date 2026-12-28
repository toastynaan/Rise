// The paving of the old streets. The ground and the grass share it, so that
// grass grows exactly where a slab is gone. Include flat_noise first.

// Width and depth of one slab, in meters.
const vec2 SLAB = vec2(2.1, 1.35);

// x is how far inside its slab a place is, in meters. y is a number of its own
// for each slab. z is 1 where the slab is gone.
vec3 get_slab(vec2 at) {
	vec2 grid = at / SLAB;
	float row = floor(grid.y);
	float shift = 0.5 * mod(row, 2.0) + 0.3 * flat_hash(vec2(row, 3.0));
	grid.x += shift;
	vec2 cell = floor(grid);
	vec2 inside = (0.5 - abs(fract(grid) - 0.5)) * SLAB;
	float own = flat_hash(cell + 11.0);
	vec2 middle = (cell + 0.5 - vec2(shift, 0.0)) * SLAB;
	float worn_out = flat_noise(middle * 0.085 + 31.0) * 0.85 + own * 0.30;
	return vec3(min(inside.x, inside.y), own, step(worn_out, 0.40));
}
