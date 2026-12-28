// A small bright butterfly: two wings that fold and open. Used by ForestAir
// on particles, so every one keeps its own beat and its own colour.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

const vec3 _WINGS[4] = {vec3(1.0, 0.62, 0.10), vec3(0.98, 0.94, 0.80), vec3(0.20, 0.62, 1.0), vec3(1.0, 0.84, 0.22)};
uniform float energy = 1.3;

varying flat vec3 wing_color;

void vertex() {
	float own = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
	wing_color = _WINGS[int(own * 3.99)];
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
