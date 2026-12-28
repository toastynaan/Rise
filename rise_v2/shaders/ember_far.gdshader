// Black outlines far beyond the edge of the Ember Realm. They stand in front
// of the glowing haze and turn into it towards their feet. Used by EmberEdge.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec3 top_color : source_color = vec3(0.13, 0.06, 0.13);
uniform vec3 foot_color : source_color = vec3(0.55, 0.18, 0.12);
uniform float height = 30.0;

varying float rise;

void vertex() {
	rise = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	ALBEDO = mix(foot_color, top_color, smoothstep(0.0, height, rise));
}
