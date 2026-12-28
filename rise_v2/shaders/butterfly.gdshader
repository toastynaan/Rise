// A small glowing butterfly: two wings that fold and open. Used by
// ForestAir on particles, so every one keeps its own beat.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 wing_color : source_color = vec3(0.35, 0.72, 1.0);
uniform float energy = 2.2;

void vertex() {
	float own = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
	float beat = sin(TIME * mix(9.0, 14.0, own) + own * 40.0);
	float open = mix(0.15, 1.25, beat * 0.5 + 0.5);
	float side = sign(VERTEX.x);
	float width = abs(VERTEX.x);
	VERTEX.x = side * width * cos(open);
	VERTEX.y += width * sin(open);
	VERTEX *= mix(0.7, 1.2, own);
}

void fragment() {
	ALBEDO = wing_color * energy;
}
