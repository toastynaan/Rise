shader_type spatial;
// The light that shows through a Ruptured body: thin glowing cracks laid
// over its chest. INSTANCE_CUSTOM.x = seed, y = strength.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.4, 0.72, 1.0, 1.0);
uniform vec4 pale : source_color = vec4(0.92, 0.98, 1.0, 1.0);

varying vec3 rest;
varying flat vec2 custom;

vec2 cell(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

void vertex() {
	custom = INSTANCE_CUSTOM.xy;
	rest = VERTEX;
}

void fragment() {
	vec2 p = vec2(rest.x + rest.z, rest.y) * 7.0 + custom.x * 40.0;
	vec2 base = floor(p);
	float first = 8.0;
	float second = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 at = base + vec2(float(x), float(y));
			float d = distance(p, at + cell(at));
			if (d < first) { second = first; first = d; } else if (d < second) { second = d; }
		}
	}
	float crack = 1.0 - smoothstep(0.03, 0.14, second - first);
	float beat = 0.75 + 0.25 * sin(TIME * 7.0 + custom.x * 20.0);
	ALBEDO = mix(tint.rgb, pale.rgb, crack);
	ALPHA = clamp(crack * beat * custom.y, 0.0, 1.0);
}
