shader_type spatial;
// A string of running blood on a cylinder. Lumps travel along it, and it
// thins out toward one end.
// Used by BloodFx.
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;

uniform vec3 deep : source_color = vec3(0.15, 0.0, 0.005);
uniform vec3 bright : source_color = vec3(0.6, 0.015, 0.03);
uniform float opacity = 1.0;

void vertex() {
	float lump = 0.55 + 0.45 * sin(UV.y * 18.0 - TIME * 22.0 + NODE_POSITION_WORLD.x);
	VERTEX.xz *= mix(0.35, 1.0, lump);
}

void fragment() {
	float core = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(deep, bright, pow(core, 3.0));
	ALPHA = smoothstep(0.0, 0.5, core) * opacity;
}
