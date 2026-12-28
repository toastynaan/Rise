// The danger colour closing in from the edges of the screen when the player
// is hurt. Two flat shapes with hard, torn edges. The middle stays clear, so
// the player and what is hitting them can still be read. See hurt_flash.gd.
shader_type canvas_item;

uniform vec4 danger : source_color = vec4(1.0, 0.18, 0.525, 1.0);
uniform vec4 deep : source_color = vec4(0.25, 0.02, 0.13, 1.0);
// 0 is nothing, 1 is the hardest blow.
uniform float strength : hint_range(0.0, 1.0) = 0.0;

float torn(vec2 uv) {
	// Once around the screen is 1, so whole numbers of teeth meet up.
	float along = atan(uv.y - 0.5, uv.x - 0.5) / TAU;
	float teeth = abs(fract(along * 37.0) - 0.5) + abs(fract(along * 59.0 + 0.3) - 0.5) * 0.7;
	return teeth * 0.10;
}

void fragment() {
	// 0 at the edges and in the corners, 1 in the middle.
	float middle = 16.0 * UV.x * (1.0 - UV.x) * UV.y * (1.0 - UV.y);
	float reach = strength * (0.10 + torn(UV));
	float soft = fwidth(middle) + 0.0005;
	float outer = 1.0 - smoothstep(reach * 0.55 - soft, reach * 0.55 + soft, middle);
	float inner = 1.0 - smoothstep(reach - soft, reach + soft, middle);
	COLOR = mix(danger, deep, outer);
	COLOR.a = inner * step(0.001, strength) * mix(0.9, 0.8, outer);
}
