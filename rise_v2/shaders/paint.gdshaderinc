// The painted look that every attack shares: flat bands of colour with hard
// borders and a dark edge, so an effect reads on sunny grass and in a dark
// cave alike. Light that is only added to the picture vanishes on grass.
//
// A shader works out one number for each point, its heat, and paint() turns
// that into a colour. 0 is nothing, then come the ink edge, the deep, the
// middle and the core colour. Fading means taking heat away, not alpha.
// Render with blend_premul_alpha and hand both numbers on:
//   vec4 done = paint(heat, ink, deep, mid, core);
//   ALBEDO = done.rgb; ALPHA = done.a; PREMUL_ALPHA_FACTOR = 1.0;

const float INK_AT = 0.06;
const float DEEP_AT = 0.2;
const float MID_AT = 0.42;
const float CORE_AT = 0.74;

float paint_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float paint_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(paint_hash(cell), paint_hash(cell + vec2(1.0, 0.0)), f.x), mix(paint_hash(cell + vec2(0.0, 1.0)), paint_hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// A border that is hard at any distance.
float hard(float border, float value) {
	float soft = clamp(fwidth(value) * 0.8, 0.0005, 0.12);
	return smoothstep(border - soft, border + soft, value);
}

vec4 paint(float heat, vec3 ink, vec3 deep, vec3 mid, vec3 core) {
	float covered = hard(INK_AT, heat);
	vec3 painted_tone = mix(ink, deep, hard(DEEP_AT, heat));
	painted_tone = mix(painted_tone, mid, hard(MID_AT, heat));
	painted_tone = mix(painted_tone, core, hard(CORE_AT, heat));
	// The ink lets a little of the world through, so it stays an edge.
	float painted_cover = covered * mix(0.72, 0.96, hard(DEEP_AT, heat));
	return vec4(painted_tone * painted_cover, painted_cover);
}

// A pointed stroke along x: 1 on its middle line, 0 at its border.
float stroke(vec2 p, float reach, float width) {
	float x = p.x / reach;
	float room = width * max(1.0 - x * x, 0.0);
	return clamp(1.0 - abs(p.y) / max(room, 0.0001), 0.0, 1.0) * step(abs(x), 1.0);
}

mat2 turned(float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return mat2(vec2(c, s), vec2(-s, c));
}
