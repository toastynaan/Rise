shader_type spatial;
// A pool of blood seen from above, on a flat square from -1 to 1. Its edge
// creeps in and out and slow waves run over it.
// Used by CrimsonPoolZone.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 deep : source_color = vec3(0.1, 0.0, 0.003);
uniform vec3 bright : source_color = vec3(0.4, 0.006, 0.014);
uniform float opacity = 1.0;
// Above 0 the surface turns in toward the middle, like a drain.
uniform float churn = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

float height(vec2 p) {
	return noise(p * 5.0 + vec2(TIME * 0.5, -TIME * 0.35)) * 0.65 + noise(p * 12.0 - vec2(TIME * 0.7, TIME * 0.3)) * 0.35;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	vec2 around = normalize(p + vec2(0.0001));
	float edge = 0.86 + 0.12 * noise(around * 2.6 + TIME * 0.25) - 0.05 * noise(around * 9.0 - TIME * 0.4);
	float body = smoothstep(edge, edge - 0.05, radius);
	float turn = churn * (1.0 - radius) * 3.0 + churn * TIME * 0.8;
	p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	float here = height(p);
	vec2 slope = vec2(height(p + vec2(0.03, 0.0)) - here, height(p + vec2(0.0, 0.03)) - here);
	float rings = 0.5 + 0.5 * sin(radius * 26.0 + TIME * 3.0);
	// The lip of the pool is thin, so it is brighter there.
	float lip = smoothstep(edge - 0.2, edge - 0.03, radius);
	ALBEDO = mix(deep, bright, clamp(here * 0.55 + lip * 0.45 + rings * churn * 0.3, 0.0, 1.0));
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz * -7.0);
	ROUGHNESS = 0.2;
	SPECULAR = 0.7;
	EMISSION = bright * (lip * 0.12 + smoothstep(0.6, 0.8, here) * 0.12);
	ALPHA = body * opacity * 0.95;
}
