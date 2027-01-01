// The colours of Fire. Every move of the school paints with this one function.

// Yellow at 1, then orange, rust, brown, and at 0 the purple of cold smoke.
vec3 fire_color(float heat, float glow) {
	vec3 tone = mix(vec3(0.105, 0.058, 0.062), vec3(0.17, 0.034, 0.012), smoothstep(0.14, 0.2, heat));
	tone = mix(tone, vec3(0.41, 0.05, 0.003), smoothstep(0.3, 0.37, heat));
	tone = mix(tone, vec3(1.0, 0.17, 0.006), smoothstep(0.48, 0.58, heat));
	tone = mix(tone, vec3(1.0, 0.42, 0.014) * mix(1.0, glow, 0.4), smoothstep(0.66, 0.76, heat));
	return mix(tone, vec3(1.0, 0.87, 0.11) * glow, smoothstep(0.84, 0.95, heat));
}
