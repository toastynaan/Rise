// The colours of lightning: a white-hot line, electric blue around it, and a deep
// blue glow. Everything in schools/lightning/ is painted with these.
//
// The glow also darkens what is behind it. Light that is only added to the
// picture vanishes on sunny grass.

const vec3 ELECTRIC_DEEP = vec3(0.012, 0.050, 0.420);
const vec3 ELECTRIC_MID = vec3(0.080, 0.330, 0.760);
const vec3 ELECTRIC_CORE = vec3(0.84, 0.95, 1.0);

float electric_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float electric_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(electric_hash(cell), electric_hash(cell + vec2(1.0, 0.0)), f.x), mix(electric_hash(cell + vec2(0.0, 1.0)), electric_hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// Lays a colour over what is there. `done` holds colour times cover, and cover.
vec4 electric_over(vec4 done, vec3 color, float cover) {
	return vec4(color * cover, cover) + done * (1.0 - cover);
}

// A line of lightning: a hairline that is white-hot, and light around it that fades
// out softly. There are no bands and no outline. `across` is 0 on its middle and 1
// where its glow ends. `light` runs from 1 to 0 as it dies: it gets thinner, not
// greyer. `core` is how wide the white part is.
vec4 electric_strand(float across, float light, vec3 tint, float core) {
	float shown = smoothstep(0.0, 0.15, light);
	float thin = core * mix(0.5, 1.0, light);
	float far = pow(clamp(1.0 - across, 0.0, 1.0), 2.6) * (0.2 + 0.8 * light);
	float near = exp(-across * across / (thin * thin * 7.0));
	float hot = exp(-across * across / (thin * thin));
	vec4 done = electric_over(vec4(0.0), tint * tint * vec3(0.7, 0.5, 1.0), far * 0.42);
	done = electric_over(done, tint * 1.2 + vec3(0.02, 0.05, 0.0), near * 0.8);
	done = electric_over(done, ELECTRIC_CORE * 1.7, hot);
	return done * shown;
}

vec4 electric_line(float across, float light, vec3 tint) {
	return electric_strand(across, light, tint, 0.1);
}

// The same colours for a number from 0 (nothing) to 1 (white-hot).
vec4 electric_heat(float heat, vec3 tint) {
	vec4 done = electric_over(vec4(0.0), tint * tint * vec3(0.7, 0.5, 1.0), smoothstep(0.0, 0.7, heat) * 0.5);
	done = electric_over(done, tint * 1.2, smoothstep(0.3, 0.85, heat) * 0.85);
	return electric_over(done, ELECTRIC_CORE * 1.6, smoothstep(0.7, 1.0, heat));
}
