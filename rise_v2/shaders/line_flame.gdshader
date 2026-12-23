// A hanging line in the moment it ignites: a sheet of flame that bursts out
// of it, licks upward and is eaten away. Used by HangingLinesView and
// HorizonBlade. UV.y runs along the line, UV.x from the bottom to the top.
//
// Per piece: INSTANCE_CUSTOM x = age (0 to 1), y = seed, z = length in m.
//            COLOR r, g = 1 where the line starts or ends.
// UV2.x is 1 on the ribbon that lies flat. It is only a faint glow.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 deep_color : source_color = vec3(0.6, 0.05, 0.01);
uniform vec3 mid_color : source_color = vec3(1.0, 0.33, 0.04);
uniform vec3 core_color : source_color = vec3(1.0, 0.86, 0.5);

varying flat vec3 state;
varying flat vec2 ends;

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
	state = INSTANCE_CUSTOM.xyz;
	ends = COLOR.rg;
}

void fragment() {
	float age = state.x;
	float meters = UV.y * state.z;
	float up = (UV.x - 0.5) * 2.0;
	// Single flames stand side by side along the line and lick upward.
	float lean = up * 0.35 * (noise(vec2(meters * 0.8, state.y * 9.0)) - 0.5);
	float along = (meters + lean) * 2.6 + state.y * 30.0;
	float tongues = noise(vec2(along, up * 0.8 - age * 3.0)) * 0.6 + noise(vec2(along * 2.7, up * 2.2 - age * 7.0)) * 0.4;
	tongues = smoothstep(0.2, 0.85, tongues);
	float reach = up > 0.0 ? 0.16 + 0.95 * tongues : 0.12 + 0.3 * tongues;
	// The first and last flames of a line are the smallest.
	reach *= mix(1.0, smoothstep(0.0, 1.3, meters), ends.x) * mix(1.0, smoothstep(0.0, 1.3, state.z - meters), ends.y);
	float body = 1.0 - abs(up) / max(reach, 0.001);
	// Holes open as it burns out.
	float holes = noise(vec2(along * 1.4, up * 3.0 - age * 5.0));
	float left = body - age * (0.15 + 0.9 * holes);
	float heat = left * (1.5 - age);
	vec3 color = mix(deep_color, mid_color, smoothstep(0.0, 0.35, heat));
	color = mix(color, core_color, smoothstep(0.4, 1.0, heat));
	ALBEDO = color * (1.2 - 0.3 * age);
	// Close to the camera it thins out, so it never hides the player.
	float near = smoothstep(2.0, 7.5, -VERTEX.z);
	ALPHA = smoothstep(0.0, 0.3, left) * (1.0 - smoothstep(0.55, 1.0, age)) * mix(0.9, 0.35, UV2.x) * mix(0.12, 1.0, near);
}
