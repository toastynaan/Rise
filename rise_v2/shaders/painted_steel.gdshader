// Steel as a painter sees it: every face is one flat tone, the one that
// looks at the light is white. Used by SwordMesh and everything else that
// flies and cuts. The outline is painted_steel_edge.gdshader.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform vec3 deep : source_color = vec3(0.35, 0.47, 0.75);
uniform vec3 mid : source_color = vec3(0.77, 0.85, 1.0);
uniform vec3 core : source_color = vec3(1.0);
// The colour of a school that burns in the steel, and how much of it.
uniform vec3 charge_color : source_color = vec3(1.0, 0.8, 0.42);
uniform float charge = 0.0;

varying vec3 rest;

void vertex() {
	rest = VERTEX;
}

void fragment() {
	vec3 way = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float light = dot(way, normalize(vec3(-0.35, 0.8, 0.45))) * 0.5 + 0.5;
	// A gleam that runs from the guard to the point, now and then.
	float gleam = step(0.94, sin(rest.z * 2.2 + TIME * 5.0 + NODE_POSITION_WORLD.x * 2.0));
	vec3 color = mix(deep, mid, step(0.34, light));
	color = mix(color, core, max(step(0.68, light), gleam));
	float veins = step(0.6, fract(rest.z * 5.0 - TIME * 3.0 + rest.x * 4.0)) * 0.5 + 0.5;
	ALBEDO = mix(color, charge_color * (0.7 + light * 0.7), charge * veins);
}
