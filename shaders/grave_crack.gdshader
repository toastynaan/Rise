// A crack in the floor with green light inside. `reach` runs from 0 to 1
// as it opens along the sheet. Used by GraveCrack.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 color : source_color = vec3(0.07, 0.86, 0.55);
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
	float width = (0.3 + 0.2 * jag(meters * 3.0)) * taper * (0.35 + 0.65 * fade) + 0.0005;
	// Black lips, and light from below that dies down first.
	float heat = (1.0 - across / width) * mix(0.55, 1.35, fade);
	vec4 done = paint(heat, vec3(0.003, 0.018, 0.012), color * 0.3, color, vec3(0.78, 1.0, 0.9) * 1.2);
	done *= clamp(fade * 2.0, 0.0, 1.0);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
