// A candle flame that sways, each one in its own time. Its foot is at the
// bottom of the mesh. Used by CryptLook for all candles and soul lanterns.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 flame_color : source_color = vec3(1.0, 0.70, 0.30);
uniform float shine = 1.75;

varying float glimmer;

void vertex() {
	vec3 stands = MODEL_MATRIX[3].xyz;
	float own = fract(sin(dot(stands.xz, vec2(12.9, 78.2))) * 43758.5) * 6.28;
	float time = TIME * 5.0 + own + VERTEX.x * 9.0;
	float high = clamp(VERTEX.y - 0.3, 0.0, 3.0);
	VERTEX.x += sin(time) * 0.05 * high;
	VERTEX.z += cos(time * 0.83) * 0.05 * high;
	glimmer = 0.85 + 0.15 * sin(time * 1.9) * sin(time * 0.7);
}

void fragment() {
	ALBEDO = mix(flame_color, vec3(1.0, 0.95, 0.70), 0.18) * shine * glimmer;
}
