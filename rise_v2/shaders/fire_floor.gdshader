// Burning floor, seen from above on a flat square: a scorched patch with an
// uneven edge and glowing cracks. Used by FirePatchesView and FireFx.
// INSTANCE_CUSTOM  x = seed, y = how strong it glows (0 to 2),
//                  z = how solid the scorch is (0 to 1), w = 1 for molten
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 ember_color : source_color = vec3(1.0, 0.3, 0.04);
uniform vec3 core_color : source_color = vec3(1.0, 0.76, 0.32);

varying flat vec4 custom;
varying vec2 place;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	custom = INSTANCE_CUSTOM;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float reach = length(UV * 2.0 - 1.0);
	vec2 spot = place + custom.x * 13.0;
	float rough = noise(spot * 1.7) * 0.6 + noise(spot * 5.0) * 0.4;
	float inside = 1.0 - smoothstep(0.62, 0.98, reach + (rough - 0.5) * 0.42);
	// Cracks run where two layers of noise cross.
	float vein = abs(noise(spot * 3.1) - noise(spot * 3.1 + 17.0));
	float crack = 1.0 - smoothstep(0.01, 0.08 + custom.w * 0.2, vein);
	float breath = 0.65 + 0.35 * sin(TIME * 3.0 + rough * 12.0 + custom.x * 20.0);
	float bed = smoothstep(0.35, 0.9, rough + noise(spot * 2.0 - TIME * 0.35) * 0.4 - 0.25);
	float glow = (crack * (0.6 + custom.w * 0.35) + bed * (0.28 + custom.w * 0.7)) * breath * custom.y * inside;
	ALBEDO = mix(ember_color, core_color, clamp(glow - 0.45, 0.0, 1.0)) * glow;
	ALPHA = inside * custom.z * (0.55 + 0.3 * rough);
	PREMUL_ALPHA_FACTOR = 1.0;
}
