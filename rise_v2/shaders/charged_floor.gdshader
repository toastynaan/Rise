// What lightning leaves on the floor, on a flat square from -1 to 1. Used by
// FloorCharges.
// INSTANCE_CUSTOM  x = seed, y = how far its time has run (0 to 1),
//                  z = 0 a live floor, 1 a mark where a bolt will strike,
//                  2 a burn
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 glow : source_color = vec3(1.0, 0.84, 0.28);

varying flat vec4 custom;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// Jagged lines that run out from the middle.
float rays(float angle, float reach, float count, float seed, float beat) {
	float lane = angle * count;
	float slot = floor(lane);
	float bend = (noise(vec2(reach * 14.0, slot * 7.0 + seed * 31.0 + beat)) - 0.5) * 0.9;
	float away = abs(fract(lane) - 0.5 + bend * smoothstep(0.0, 0.3, reach));
	float far = 0.45 + 0.55 * hash(vec2(slot, seed + beat * 0.1));
	return smoothstep(0.075, 0.0, away * (0.35 + reach)) * smoothstep(far, far - 0.25, reach);
}

void vertex() {
	custom = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	float reach = length(place);
	float angle = atan(place.y, place.x) / TAU + 0.5;
	float beat = floor(TIME * 12.0 + custom.x * 5.0);
	float edge = smoothstep(1.0, 0.85, reach);
	vec3 color = vec3(0.0);
	float cover = 0.0;
	if (custom.z < 0.5) {
		float fade = 1.0 - smoothstep(0.6, 1.0, custom.y);
		float crawl = rays(angle, reach, 9.0, custom.x, beat);
		float rim = smoothstep(0.045, 0.0, abs(reach - 0.92)) * (0.45 + 0.55 * noise(vec2(angle * 40.0, beat)));
		color = (glow * (0.05 * (1.0 - reach) + crawl * 0.42 + rim * 0.13) + vec3(1.0) * crawl * crawl * 0.12) * smoothstep(0.0, 0.2, reach) * fade * edge;
	} else if (custom.z < 1.5) {
		// The ring closes until the bolt comes down.
		float ring = smoothstep(0.045, 0.0, abs(reach - mix(0.95, 0.12, custom.y)));
		float rim = smoothstep(0.05, 0.0, abs(reach - 0.93));
		float notch = step(0.5, fract(angle * 8.0 + custom.y * 0.6));
		color = glow * (ring * 0.4 + rim * notch * 0.24 + 0.02 * edge) * edge * smoothstep(0.0, 0.1, custom.y);
	} else {
		float grain = noise(place * 5.0 + custom.x * 40.0);
		float burn = smoothstep(0.95, 0.15, reach + (grain - 0.5) * 0.5);
		float fork = rays(angle, reach, 7.0, custom.x, 0.0);
		float fade = 1.0 - smoothstep(0.55, 1.0, custom.y);
		cover = clamp(burn * 0.6 + fork * 0.75, 0.0, 0.82) * fade * edge;
		float ember = 1.0 - smoothstep(0.0, 0.16, custom.y);
		color = vec3(0.012, 0.011, 0.014) * cover + glow * fork * ember * 0.7;
	}
	ALBEDO = color;
	ALPHA = cover;
	PREMUL_ALPHA_FACTOR = 1.0;
}
