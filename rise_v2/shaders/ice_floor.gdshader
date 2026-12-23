// Frozen floor, seen from above on a flat square: rime, clear ice or deep
// snow. Used by IceSheetsView.
// INSTANCE_CUSTOM  x = seed, y = how solid it is (0 to 1),
//                  z = 0 for rime, 1 for ice, 2 for snow,
//                  w = how far it has grown (0 to 1)
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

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

// Distance to the border between two crystals, 0 on the border.
float cells(vec2 p) {
	vec2 cell = floor(p);
	float nearest = 8.0;
	float second = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 other = cell + vec2(float(x), float(y));
			float d = distance(p, other + vec2(hash(other), hash(other + 31.7)));
			second = d < nearest ? nearest : min(second, d);
			nearest = min(nearest, d);
		}
	}
	return second - nearest;
}

void vertex() {
	custom = INSTANCE_CUSTOM;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float reach = length(at) / max(custom.w, 0.01);
	vec2 spot = place + custom.x * 13.0;
	float rough = noise(spot * 1.9) * 0.6 + noise(spot * 6.0) * 0.4;
	float inside = 1.0 - smoothstep(0.72, 0.98, reach + (rough - 0.5) * 0.36);
	float border = 1.0 - smoothstep(0.0, 0.07, cells(spot * 1.1));
	vec2 bent = spot + vec2(rough, noise(spot * 3.0 + 9.0)) * 0.5;
	float needle = (1.0 - smoothstep(0.0, 0.3, cells(bent * vec2(5.5, 2.4)))) * smoothstep(0.25, 0.7, rough);
	vec3 color;
	float solid;
	if (custom.z < 0.5) {
		color = mix(vec3(0.10, 0.22, 0.31), vec3(0.36, 0.52, 0.61), needle);
		solid = 0.2 + needle * 0.3 + rough * 0.18;
		ROUGHNESS = 0.45;
	} else if (custom.z < 1.5) {
		color = mix(vec3(0.014, 0.045, 0.07), vec3(0.05, 0.12, 0.16), rough);
		color = mix(color, vec3(0.24, 0.38, 0.45), border * 0.6);
		solid = 0.72 + border * 0.2;
		// Rime along the rim.
		float rim = smoothstep(0.55, 0.85, reach + (rough - 0.5) * 0.3);
		color = mix(color, vec3(0.36, 0.50, 0.58), rim * (0.35 + needle * 0.5));
		ROUGHNESS = mix(0.05, 0.4, rim);
	} else {
		float drift = noise(spot * 1.2) * 0.6 + noise(spot * 4.0) * 0.4;
		color = mix(vec3(0.08, 0.12, 0.17), vec3(0.24, 0.30, 0.35), drift);
		solid = 0.95;
		ROUGHNESS = 0.95;
	}
	ALBEDO = color;
	SPECULAR = 0.5;
	EMISSION = color * 0.05;
	ALPHA = inside * solid * custom.y;
}
