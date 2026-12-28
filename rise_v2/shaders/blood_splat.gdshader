// A flat blood splat on the floor. Used by BloodSplats.
//
// The shape is a ragged blob drawn from noise, so no texture is needed.
// INSTANCE_CUSTOM.x is a random seed that makes every splat different. The
// other three are a colour for what does not bleed red. All 0 is blood.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

uniform vec3 blood_color : source_color = vec3(0.38, 0.008, 0.014);

varying float seed;
varying flat vec3 paint;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(cell);
	float b = hash(cell + vec2(1.0, 0.0));
	float c = hash(cell + vec2(0.0, 1.0));
	float d = hash(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	seed = INSTANCE_CUSTOM.x * 50.0;
	paint = INSTANCE_CUSTOM.yzw;
	if (paint.r + paint.g + paint.b <= 0.0) {
		paint = blood_color;
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	vec2 around = normalize(p + vec2(0.0001));
	// The edge wobbles in and out around the blob.
	float edge = 0.42 + 0.3 * noise(around * 1.7 + seed) + 0.18 * noise(around * 5.0 + seed * 1.3);
	float blob = smoothstep(edge, edge - 0.07, radius);
	// A few small drops outside the main blob.
	float drops = smoothstep(0.78, 0.86, noise(p * 6.0 + seed)) * smoothstep(1.0, 0.8, radius);
	float alpha = max(blob, drops);
	ALBEDO = paint * (0.75 + 0.25 * noise(p * 3.0 + seed));
	// Wet, but not a mirror: any smoother and the moon turns it pure white.
	ROUGHNESS = 0.42;
	SPECULAR = 0.12;
	ALPHA = alpha * 0.93;
}
