// A crack in the floor with violet light inside. `reach` runs from 0 to 1
// as it opens along the sheet. Used by GraveCrack.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 color : source_color = vec3(0.6, 0.28, 1.0);
uniform float length_m = 5.0;
uniform float reach = 0.0;
uniform float fade = 1.0;
uniform float seed = 0.0;

float hash(float n) {
	return fract(sin(n * 127.1 + seed) * 43758.5453);
}

float jag(float x) {
	float cell = floor(x);
	return mix(hash(cell), hash(cell + 1.0), fract(x)) - 0.5;
}

void fragment() {
	// UV.y is 0 at the far end of the sheet.
	float along = 1.0 - UV.y;
	float meters = along * length_m;
	float middle = jag(meters * 1.6) * 0.4 + jag(meters * 4.3) * 0.16;
	float across = abs((UV.x * 2.0 - 1.0) - middle);
	float taper = smoothstep(0.0, 0.05, along) * smoothstep(1.0, 0.92, along) * step(along, reach);
	float width = (0.1 + 0.09 * jag(meters * 3.0)) * taper * (0.35 + 0.65 * fade);
	float gap = 1.0 - smoothstep(width * 0.75, width, across);
	float core = 1.0 - smoothstep(0.0, width * 0.7, across);
	float glow = exp(-across * 6.0) * taper;
	ALBEDO = mix(color * 0.9, vec3(0.95, 0.85, 1.0), core * 0.75 * fade) * (gap * core * fade + glow * 0.8);
	ALPHA = clamp(max(gap, glow * 0.6) * fade, 0.0, 1.0) * step(0.001, taper);
}
