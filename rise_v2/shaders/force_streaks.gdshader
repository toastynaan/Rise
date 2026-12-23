shader_type spatial;
// Streaks of air that spiral into a well, on a flat square from -1 to 1.
// Used by WellSwirl.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.85, 0.72, 0.43, 1.0);
uniform float opacity = 1.0;
uniform float speed = 0.9;

float hash(float n) {
	return fract(sin(n * 91.7) * 4375.5);
}

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	float reach = length(place);
	// The lanes curl tighter toward the middle.
	float turn = atan(place.y, place.x) / TAU + 0.5 + 0.22 / (reach + 0.25) + TIME * 0.12;
	float lanes = turn * 64.0;
	float lane = mod(floor(lanes), 64.0);
	float across = abs(fract(lanes) - 0.5) * 2.0;
	float along = fract(reach * 1.3 + TIME * speed * (0.6 + 0.8 * hash(lane)) + hash(lane + 3.0));
	float streak = smoothstep(0.55, 1.0, along) * smoothstep(1.0, 0.98, along);
	streak *= smoothstep(1.0, 0.2, across) * step(0.3, hash(lane + 11.0));
	float mask = smoothstep(1.0, 0.75, reach) * smoothstep(0.08, 0.3, reach);
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.95, 0.85), streak * 0.4);
	ALPHA = streak * mask * 0.55 * opacity;
}
