// The colours of Fire. Every move of the school paints with this one function.

// Pale at 1, then orange, a deep red, and at 0 the dark brown of cold smoke.
vec3 fire_color(float heat, float glow) {
	vec3 tone = mix(vec3(0.050, 0.040, 0.036), vec3(0.120, 0.030, 0.014), smoothstep(0.05, 0.28, heat));
	tone = mix(tone, vec3(0.400, 0.055, 0.008), smoothstep(0.24, 0.46, heat));
	tone = mix(tone, vec3(0.880, 0.190, 0.018), smoothstep(0.42, 0.66, heat));
	tone = mix(tone, vec3(1.0, 0.44, 0.070) * mix(1.0, glow, 0.4), smoothstep(0.62, 0.84, heat));
	return mix(tone, vec3(1.0, 0.78, 0.36) * glow, smoothstep(0.82, 1.02, heat));
}
