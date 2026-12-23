// Bones, spikes, hands and grave dirt. The colour is in the mesh. COLOR.a
// of the copy is how much violet light it gives off. See MeshPieces.
shader_type spatial;

uniform vec3 glow_color : source_color = vec3(0.66, 0.32, 1.0);
uniform float glow_strength = 2.6;
// Scales COLOR.a. 0 for a single mesh, which has no colour of its own.
uniform float shine_strength = 1.0;

varying float glow;
varying float shine;
varying vec3 rest;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void vertex() {
	glow = UV2.y;
	shine = COLOR.a * shine_strength;
	rest = VERTEX;
}

void fragment() {
	ALBEDO = COLOR.rgb * (0.75 + 0.35 * hash(floor(rest * 24.0)));
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	EMISSION = glow_color * (glow * glow_strength + shine * (0.08 + rim * 0.9));
}
