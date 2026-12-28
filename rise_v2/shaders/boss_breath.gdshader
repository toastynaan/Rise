// Fire out of a boss's mouth: a flat, wide tongue that rolls away from it.
// The side of a cylinder has UV.y from 0 to 0.5: here from the mouth to the far
// end. Used by BossBreath.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 hot : source_color = vec3(1.0, 0.93, 0.62);
uniform vec3 flame : source_color = vec3(1.0, 0.48, 0.14);
uniform vec3 ember : source_color = vec3(0.55, 0.09, 0.05);
/// How far the fire has come, and how far it has already burned out.
uniform float reach = 1.0;
uniform float gone = 0.0;
/// The inner layer is hotter and thinner.
uniform float heat = 0.0;
uniform float seed = 0.0;
/// The middle of the player. The fire opens between them and the camera.
uniform vec3 player = vec3(0.0, -1000.0, 0.0);

varying float lump;
varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

float roll(vec2 uv) {
	// Both ends of the way around meet, so there is no seam.
	vec2 round_way = vec2(cos(uv.x * TAU), sin(uv.x * TAU));
	float big = noise(vec2(round_way.x * 8.0 + round_way.y * 2.0 + seed, uv.y * 11.0 - TIME * 12.0));
	float small = noise(vec2(round_way.x * 19.0 - round_way.y * 5.0 - seed, uv.y * 26.0 - TIME * 22.0));
	return big * 0.62 + small * 0.38;
}

void vertex() {
	vec2 place = vec2(UV.x, UV.y * 2.0);
	lump = roll(place);
	// Tongues grow towards the end.
	VERTEX.xz *= 0.72 + lump * mix(0.25, 0.75, place.y);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float far = UV.y * 2.0;
	float n = roll(vec2(UV.x, far));
	// Full of holes, so that whoever stands in it can still be seen. Torn open
	// towards the end, and at both fronts.
	float hole = mix(0.40, 0.60, far) + heat * 0.05;
	hole += smoothstep(reach - 0.12, reach, far) + (1.0 - smoothstep(gone - 0.15, gone + 0.02, far)) * step(0.001, gone);
	vec3 look = normalize(world - CAMERA_POSITION_WORLD);
	float depth = dot(player - CAMERA_POSITION_WORLD, look);
	float beside = length(player - CAMERA_POSITION_WORLD - look * depth);
	float away = distance(world, CAMERA_POSITION_WORLD);
	if (away < depth + 0.6) {
		hole += 1.0 - smoothstep(0.9, 1.7, beside);
	}
	// Never a wall of fire right in front of the camera.
	hole += 0.6 * (1.0 - smoothstep(2.5, 4.8, away));
	if (n < hole || far > reach) {
		discard;
	}
	// Three flat steps of colour: dark at the rim of a tongue, hot inside.
	float warmth = n - hole + heat * 0.05 - far * 0.08;
	vec3 color = mix(ember, flame, step(0.03, warmth));
	color = mix(color, hot, step(0.13, warmth));
	ALBEDO = color * (1.0 + 0.4 * step(0.13, warmth));
}
