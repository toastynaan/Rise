// The last step of every picture: the colours of an old console. Each pixel of
// the small picture gets one of 40 steps of red, green and blue, and a fixed
// pattern of 4 x 4 pixels hides the steps. Loud colours are pulled in first, so
// that nothing in the game can look like neon. Used by PixelScreen.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D picture : hint_screen_texture, filter_nearest, repeat_disable;
// How many pixels the small picture has.
uniform vec2 cells = vec2(960.0, 540.0);
uniform float steps = 40.0;
// How far colours may be from gray, and how hard the rest is pulled in.
uniform float calm_from = 0.42;
uniform float calm = 0.55;
uniform vec3 shade_tint : source_color = vec3(0.47, 0.49, 0.54);
uniform vec3 light_tint : source_color = vec3(0.52, 0.50, 0.46);
uniform float tint = 0.5;

float pattern(ivec2 p) {
	p = p % 4;
	int a = p.x ^ p.y;
	int value = ((a & 1) << 3) | ((p.y & 1) << 2) | (a & 2) | ((p.y & 2) >> 1);
	return (float(value) + 0.5) / 16.0;
}

void fragment() {
	vec2 cell = min(floor(SCREEN_UV * cells), cells - 1.0);
	vec3 color = texture(picture, (cell + 0.5) / cells).rgb;
	float gray = dot(color, vec3(0.3, 0.55, 0.15));
	float loud = max(color.r, max(color.g, color.b)) - min(color.r, min(color.g, color.b));
	float allowed = min(loud, calm_from + (loud - calm_from) * (1.0 - calm));
	color = gray + (color - gray) * (allowed / max(loud, 0.001));
	color *= mix(vec3(1.0), 2.0 * mix(shade_tint, light_tint, smoothstep(0.1, 0.7, gray)), tint);
	COLOR = vec4(floor(clamp(color, 0.0, 1.0) * steps + pattern(ivec2(cell))) / steps, 1.0);
}
