// How light falls on the ground, the rocks and the wood of the forest: in
// flat steps with a clear edge, never as a soft blur. See rule 4 of the art
// style in GAME.md. Leaves have a softer light of their own, see
// leaves.gdshaderinc. Include it in a surface shader of the forest. It holds
// the light() function.
//
// A shader may write `light_wobble` in fragment() to make the edges of
// lamp light uneven, and `sun_share` to dim or strengthen the sun.
#include "res://shaders/flat_noise.gdshaderinc"

varying float light_wobble;
varying float sun_share;

// A step from 0 to 1 at `edge` that is one pixel wide at any distance.
float flat_step(float edge, float value) {
	float soft = max(fwidth(value), 0.0001);
	return smoothstep(edge - soft, edge + soft, value);
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float lit = smoothstep(0.02, 0.14, facing) * smoothstep(0.38, 0.62, ATTENUATION);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit * sun_share * mix(0.72, 1.0, clamp(facing, 0.0, 1.0));
	} else {
		float reach = ATTENUATION * (0.75 + 0.5 * light_wobble);
		float steps = 0.16 * smoothstep(0.030, 0.036, reach) + 0.30 * smoothstep(0.16, 0.175, reach) + 0.54 * smoothstep(0.50, 0.53, reach);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * steps * smoothstep(-0.25, 0.15, facing);
	}
}
