shader_type spatial;
// A shockwave seen from above, on a flat square from -1 to 1. A bright
// front runs outward and drags thin streaks of dust behind it.
// Used by ForceFx.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.455, 0.518, 1.0, 1.0);
// The front itself.
uniform vec3 core_color = vec3(0.91, 0.94, 1.0);
// 0 when the wave starts, 1 when it has reached the edge.
uniform float progress = 0.0;
// Below 0 the streaks run inward: something is being drawn in.
uniform float strength = 1.0;

float hash(float n) {
	return fract(sin(n * 91.7) * 4375.5);
}

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	float reach = length(place);
	float front = mix(0.12, 0.94, progress);
	float edge = smoothstep(front + 0.05, front, reach);
	float line = edge * smoothstep(front - 0.09, front - 0.01, reach);
	float lane = floor((atan(place.y, place.x) / TAU + 0.5) * 72.0);
	float tail_length = 0.12 + 0.38 * hash(lane);
	float tail = edge * smoothstep(front - tail_length, front, reach) * step(0.35, hash(lane + 7.0));
	float fade = (1.0 - progress) * (1.0 - progress * 0.4);
	ALBEDO = mix(tint.rgb, core_color, line * 0.6);
	ALPHA = clamp((line * 0.9 + tail * 0.28) * fade * strength, 0.0, 1.0);
}
