// The blades of grass on the ledge behind the main menu. Blue is 0 at the root
// and 1 at the tip, green a tone, alpha how dry it is. Used by Vista.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform vec3 root_color : source_color = vec3(0.12, 0.30, 0.34);
uniform vec3 tip_color : source_color = vec3(0.55, 0.74, 0.42);
uniform vec3 dry_color : source_color = vec3(0.80, 0.66, 0.50);

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wind = sin(TIME * 1.3 + at.x * 0.7 + at.z * 0.4) + 0.5 * sin(TIME * 2.9 + at.x * 2.0);
	VERTEX.x += wind * 0.05 * COLOR.b;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 tip = mix(tip_color * mix(0.8, 1.1, COLOR.g), dry_color, step(0.86, COLOR.a));
	ALBEDO = mix(root_color, tip, COLOR.b);
	ROUGHNESS = 1.0;
}
