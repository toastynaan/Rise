shader_type spatial;
// The ring of light a Bastion leaves, on a flat square from -1 to 1. Only its
// line is bright. The floor inside stays visible. With `shade` it is the
// shadow of a keep that is about to fall.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 deep : source_color = vec3(0.95, 0.64, 0.22);
uniform vec3 pale : source_color = vec3(1.0, 0.95, 0.78);
uniform float strength = 1.0;
uniform float radius = 4.0;
uniform float flare = 0.0;
uniform float shade = 0.0;

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	float reach = length(place);
	float turn = atan(place.x, -place.y) / 6.2832 + 0.5;
	float gap = 1.0 / radius;
	float line = smoothstep(1.0 - gap * 0.28, 1.0 - gap * 0.2, reach) * (1.0 - smoothstep(1.0 - gap * 0.06, 1.0, reach));
	float teeth = step(0.5, fract(turn * floor(radius * 6.0) + TIME * 0.05));
	float battlement = teeth * smoothstep(1.0 - gap * 0.62, 1.0 - gap * 0.6, reach) * (1.0 - smoothstep(1.0 - gap * 0.32, 1.0 - gap * 0.3, reach));
	float inside = 1.0 - smoothstep(0.97, 1.0, reach);
	vec3 light = mix(deep, pale, clamp(line + flare, 0.0, 1.0));
	float alpha = line * 0.95 + battlement * 0.4 + inside * (0.035 + flare * 0.14) * (0.4 + reach);
	ALBEDO = mix(light, vec3(0.02, 0.015, 0.03), shade * (1.0 - line));
	ALPHA = clamp(mix(alpha, inside * 0.5 + line, shade), 0.0, 1.0) * strength;
}
