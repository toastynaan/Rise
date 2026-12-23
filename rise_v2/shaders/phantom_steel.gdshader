// A sword made of light: nearly clear in the middle, bright at its rim.
// Used by SwordMesh for phantom swords.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled;

uniform vec3 color : source_color = vec3(0.36, 0.54, 0.95);
uniform vec3 rim_color : source_color = vec3(0.88, 0.95, 1.0);

varying float along;
varying float across;

void vertex() {
	// The point lies at -0.85 and the pommel at 0.4. See SwordMesh.
	along = clamp((0.12 - VERTEX.z) / 0.97, 0.0, 1.0);
	across = clamp(abs(VERTEX.x) / 0.06, 0.0, 1.0);
}

void fragment() {
	float edge = pow(across, 3.0);
	float glow = max(edge, smoothstep(0.7, 1.0, along));
	ALBEDO = mix(color, rim_color, glow);
	ALPHA = mix(0.42, 0.95, glow);
}
