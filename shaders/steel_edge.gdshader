// The dark outline of a thin line of steel, drawn as the inside of a slightly
// thicker one. Keeps it readable in front of sunny grass. Used by SlashFlash.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(0.12, 0.17, 0.33);

void vertex() {
	VERTEX *= vec3(1.9, 1.9, 1.01);
}

void fragment() {
	ALBEDO = color;
}
