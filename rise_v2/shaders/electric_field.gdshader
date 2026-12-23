// The floor of the Electric Field, on a flat square of 2 x `size` meters
// around the player. It is a circle that stretches into a wedge. The shape
// is the same as in electric_field.gd.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// Half the width of the square, in meters.
uniform float size = 12.0;
uniform float radius = 3.4;
// 0 a circle, 1 a wedge that points along -Z.
uniform float stretch = 0.0;
uniform float wedge_length = 2.6;
uniform vec3 tint : source_color = vec3(1.0, 0.82, 0.26);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 place = (UV * 2.0 - 1.0) * size;
	float ahead = -place.y;
	float circle = length(place) - radius * mix(1.0, 0.6, stretch);
	float far = radius * wedge_length * stretch;
	float wedge = max(max(-ahead, ahead - far), abs(place.x) - (radius * 0.35 + ahead * 0.3));
	float edge = stretch > 0.05 ? min(circle, wedge) : circle;
	float beat = floor(TIME * 9.0);
	float wobble = (noise(place * 2.3 + beat * 3.1) - 0.5) * 0.35;
	float line = smoothstep(0.075, 0.0, abs(edge + 0.12 + wobble));
	float glow = smoothstep(0.7, 0.0, abs(edge + 0.12)) * step(edge, 0.0);
	// Thin currents that crawl inside.
	float web = abs(noise(place * 1.5 + vec2(beat * 0.37, -beat * 0.21)) - 0.5);
	float crawl = smoothstep(0.022, 0.0, web) * step(edge, 0.0) * step(0.55, noise(place * 0.8 - beat));
	ALBEDO = mix(tint, vec3(1.0, 0.97, 0.85), line * 0.5);
	ALPHA = clamp(line * 0.42 + glow * 0.07 + crawl * 0.24 + 0.025 * step(edge, 0.0), 0.0, 1.0);
}
