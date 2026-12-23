shader_type spatial;
// A splash of blood that runs outward, on a flat square from -1 to 1. A
// torn red front drags streaks and drops behind it.
// Used by BloodFx.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.2, 0.0, 0.008, 1.0);
uniform vec4 bright : source_color = vec4(0.62, 0.02, 0.035, 1.0);
// 0 when the splash starts, 1 when it has reached the edge.
uniform float progress = 0.0;

float hash(float n) {
	return fract(sin(n * 91.7) * 4375.5);
}

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	float reach = length(place);
	float turn = atan(place.y, place.x) / TAU + 0.5;
	float lane = floor(turn * 90.0);
	float torn = (hash(lane) - 0.5) * 0.07 + 0.03 * sin(turn * TAU * 9.0 + reach * 6.0);
	float front = mix(0.1, 0.93, progress) + torn * (0.3 + progress);
	float ahead = step(reach, front);
	float line = ahead * smoothstep(front - 0.1, front - 0.015, reach);
	float across = smoothstep(1.0, 0.35, abs(fract(turn * 90.0) - 0.5) * 2.0);
	float tail = ahead * smoothstep(front - 0.15 - 0.4 * hash(lane + 3.0), front, reach) * step(0.3, hash(lane + 7.0)) * across;
	float fade = 1.0 - progress * progress;
	ALBEDO = mix(deep.rgb, bright.rgb, line * 0.8 + tail * 0.25);
	ALPHA = clamp((line * 0.95 + tail * 0.6) * fade, 0.0, 1.0);
}
