shader_type spatial;
// The player's barrier: a thin bright outline, clear in the middle. Cracks
// grow as it wears down, and the side that was struck lights up.
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 deep : source_color = vec3(0.95, 0.66, 0.24);
uniform vec3 pale : source_color = vec3(1.0, 0.96, 0.82);
// How full it is, from 0 to 1.
uniform float share = 1.0;
uniform float strength = 1.0;
// Where the last blow landed, as a direction, and how fresh it is.
uniform vec3 hit_way = vec3(0.0, 0.0, 1.0);
uniform float hit_light = 0.0;

varying vec3 rest;

vec2 cell(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

void vertex() {
	rest = normalize(VERTEX);
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	vec2 p = vec2(atan(rest.x, rest.z) * 2.2, rest.y * 3.0) * 1.5;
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
	float crack = (1.0 - smoothstep(0.02, 0.07, second - first)) * smoothstep(0.75, 0.15, share);
	float struck = smoothstep(0.55, 1.0, dot(rest, normalize(hit_way))) * hit_light;
	ALBEDO = mix(deep, pale, clamp(rim + struck + crack * 0.5, 0.0, 1.0));
	ALPHA = clamp(rim * 0.62 + crack * (0.16 + rim * 0.5) + struck * 0.42, 0.0, 0.8) * strength;
}
