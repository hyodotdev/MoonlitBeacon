// See-through by leaving pixels out: nothing has to be sorted and it costs no blending.
bool veiled(vec2 pixel, float shown) {
	if (shown > 0.995) {
		return false;
	}
	ivec2 at = ivec2(pixel) % 4;
	int grid[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(grid[at.y * 4 + at.x]) + 0.5) / 16.0 > shown;
}
