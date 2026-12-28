// How light falls on everything in the forest (doc 14, rule 4): in flat
// steps with a clear edge, never as a soft blur. Include it in a surface
// shader of the forest. It holds the light() function.
//
// A shader may write `light_wobble` in fragment() to make the edges of
// lamp light uneven, and `moon_share` to dim or strengthen the moon.
varying float light_wobble;
varying float moon_share;

float flat_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float flat_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(flat_hash(cell), flat_hash(cell + vec2(1.0, 0.0)), f.x), mix(flat_hash(cell + vec2(0.0, 1.0)), flat_hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// A step from 0 to 1 at `edge` that is one pixel wide at any distance.
float flat_step(float edge, float value) {
	float soft = max(fwidth(value), 0.0001);
	return smoothstep(edge - soft, edge + soft, value);
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float lit = smoothstep(0.02, 0.10, facing) * smoothstep(0.42, 0.58, ATTENUATION);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit * moon_share * mix(0.6, 1.0, clamp(facing, 0.0, 1.0));
	} else {
		float reach = ATTENUATION * (0.75 + 0.5 * light_wobble);
		float steps = 0.16 * smoothstep(0.030, 0.036, reach) + 0.30 * smoothstep(0.16, 0.175, reach) + 0.54 * smoothstep(0.50, 0.53, reach);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * steps * smoothstep(-0.25, 0.15, facing);
	}
}
