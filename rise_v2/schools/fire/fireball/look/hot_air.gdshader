// The air a Fireball pushes ahead of it: a thin hood of fine streaks that
// starts in front of the nose and opens towards the back. fireball_look.tscn
// has two: a long one close to the body, and a short wide one that is torn.
// Made for a SphereMesh of radius 1. The nose points along -Z.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 air_color : source_color = vec3(0.84, 0.55, 0.38);
uniform float strength : hint_range(0.0, 1.0) = 0.6;
// Where its tip is, how long it is and how wide it opens.
uniform float ahead : hint_range(0.0, 5.0) = 2.5;
uniform float length_back : hint_range(1.0, 12.0) = 8.0;
uniform float opening : hint_range(0.3, 3.0) = 0.82;
// 0 is whole, 1 is torn to shreds.
uniform float torn : hint_range(0.0, 1.0) = 0.35;
uniform float stream : hint_range(0.0, 40.0) = 14.0;
instance uniform float seed = 0.0;
instance uniform float stretch = 1.0;
instance uniform vec3 path_bend = vec3(0.0);

varying float back;
varying vec2 around;

void vertex() {
	float share = acos(clamp(VERTEX.y, -1.0, 1.0)) / PI;
	back = share * share;
	float s = length_back * mix(0.3, 1.0, stretch) * back;
	around = length(VERTEX.xz) > 0.0001 ? normalize(VERTEX.xz) : vec2(0.0);
	VERTEX = vec3(around * opening * sqrt(s), s - ahead) + path_bend * s * s;
	NORMAL = normalize(vec3(around, -opening * 0.5 / sqrt(max(s, 0.04))));
}

void fragment() {
	float flow = back * length_back - TIME * stream;
	float shreds = paint_noise(around * 1.6 + vec2(seed * 9.0, flow * 0.22));
	float lines = paint_noise(around * 15.0 + vec2(seed * 5.0, flow * 0.16));
	float hair = paint_noise(around * 34.0 + vec2(flow * 0.12, seed * 3.0));
	// At the tip all streaks meet. There it is one smooth cap.
	float cap = 1.0 - smoothstep(0.0, 0.16, back);
	lines = mix(lines, 0.55, cap);
	hair = mix(hair, 0.5, cap);
	float facing = abs(dot(normalize(NORMAL), VIEW));
	float body = 0.35 + lines * 0.5 + hair * 0.35 + (1.0 - facing) * 0.45 - back * 0.85;
	body -= smoothstep(0.5 - torn * 0.25, 0.75, 1.0 - shreds) * (0.5 + torn);
	body *= smoothstep(0.0, 0.03, back) * (1.0 - smoothstep(0.4, 0.95, back));
	ALBEDO = air_color * mix(0.8, 1.25, hard(0.62, body));
	ALPHA = (smoothstep(0.05, 0.3, body) * 0.45 + hard(0.5, body) * 0.35) * strength * smoothstep(1.0, 3.0, length(VERTEX));
}
