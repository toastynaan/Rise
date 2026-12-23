shader_type spatial;
// A shockwave of inner power on a flat square from -1 to 1: two thin fronts
// that run outward and leave the middle empty. With a small `half_angle` it
// is a fan toward -Z. Used by KiFx.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.35, 0.63, 1.0, 1.0);
uniform vec4 pale : source_color = vec4(0.9, 0.97, 1.0, 1.0);
uniform float progress = 0.0;
uniform float strength = 1.0;
uniform float half_angle = 3.2;

float front(float reach, float at, float width) {
	return smoothstep(at + width * 0.35, at, reach) * smoothstep(at - width, at, reach);
}

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	float reach = length(place);
	float turn = abs(atan(place.x, -place.y));
	float side = 1.0 - smoothstep(half_angle - 0.08, half_angle, turn);
	float at = mix(0.1, 0.93, progress);
	float first = front(reach, at, 0.10);
	float second = front(reach, at * 0.72, 0.05);
	float cracks = step(0.72, fract(sin(floor((turn + 0.05) * 14.0) * 91.7) * 4375.5));
	float veins = cracks * smoothstep(at, at - 0.4, reach) * smoothstep(at + 0.02, at, reach);
	ALBEDO = mix(tint.rgb, pale.rgb, first * 0.8);
	ALPHA = clamp((first * 0.85 + second * 0.4 + veins * 0.22) * side * (1.0 - progress * progress) * strength, 0.0, 1.0);
}
