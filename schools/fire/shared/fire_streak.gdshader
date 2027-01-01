// A thin streak of fire that flies with its tip ahead and its tail torn: an
// ember of Ember Shot, a Flame Lance. It always turns its broad side to the
// camera. The node points along -Z. Used by fire_streak.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/fire/shared/flame.gdshaderinc"

// Half its width and its length in meters, how much of the tail is out yet, and
// a number of its own.
instance uniform vec4 shape = vec4(0.1, 1.2, 1.0, 0.0);
// 1 is white-hot.
instance uniform float white = 0.0;
uniform vec3 white_color : source_color = vec3(1.0, 0.97, 0.78);

void vertex() {
	vec3 tip = MODEL_MATRIX[3].xyz;
	vec3 onward = -normalize(MODEL_MATRIX[2].xyz);
	vec3 side = cross(onward, normalize(CAMERA_POSITION_WORLD - tip));
	side = normalize(side + vec3(0.0001));
	float back = UV.y * shape.y * shape.z;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = tip - onward * back + side * (UV.x * 2.0 - 1.0) * shape.x * 2.0;
}

void fragment() {
	float x = (UV.x * 2.0 - 1.0) * 2.0;
	float back = UV.y;
	vec2 spot = vec2(x * shape.x * 1.6, back * shape.y * 0.55) + shape.w * vec2(7.0, 3.0);
	float tear = texture(flame_noise, spot - vec2(0.0, TIME * 3.4)).b;
	float bend = (texture(flame_noise, spot * 0.6 - vec2(0.0, TIME * 2.2)).r - 0.5) * back * 1.5;
	// A sharp tip, broadest soon after it, and a long thin tail.
	float room = pow(smoothstep(0.0, 0.16, back), 0.7) * pow(1.0 - back, 0.75);
	float heat = 1.0 - abs(x + bend) / max(room, 0.001) + (tear - 0.5) * (0.35 + back * 1.5) - back * 0.35;
	float cover = smoothstep(0.0, 0.14, heat);
	vec3 tone = mix(tip_color, warm_color * 1.3, smoothstep(0.08, 0.26, heat));
	tone = mix(tone, hot_color * flame_glow, smoothstep(0.34, 0.5, heat));
	tone = mix(tone, mix(core_color, white_color, white) * flame_glow * mix(1.0, 1.25, white), smoothstep(mix(0.62, 0.45, white), mix(0.8, 0.6, white), heat));
	ALBEDO = tone * cover;
	ALPHA = cover;
	PREMUL_ALPHA_FACTOR = 1.0;
}
