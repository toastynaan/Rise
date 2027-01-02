// How light falls on the ground, the rocks and the wood of every floor: soft and
// natural. The hard edges of the old toon look are gone. What gives a surface
// its character is its texture, see psx/surface.gdshaderinc. Leaves have a light
// of their own, see leaves.gdshaderinc. Include it in a surface shader. It holds
// the light() function.
//
// A shader may write `light_wobble` in fragment() to make the edges of
// lamp light uneven, and `sun_share` to dim or strengthen the sun.
#include "res://shaders/flat_noise.gdshaderinc"
#include "res://shaders/psx/surface.gdshaderinc"

varying float light_wobble;
varying float sun_share;

// A step from 0 to 1 at `edge` that is one pixel wide at any distance.
float flat_step(float edge, float value) {
	// Not wider on the edge of a texture pixel, where a value jumps.
	float soft = clamp(fwidth(value), 0.0001, 0.04);
	return smoothstep(edge - soft, edge + soft, value);
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * clamp(facing * 0.92 + 0.08, 0.0, 1.0) * ATTENUATION * sun_share;
	} else {
		float reach = ATTENUATION * (0.9 + 0.2 * light_wobble);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * reach * clamp(facing * 0.75 + 0.25, 0.0, 1.0);
	}
}
