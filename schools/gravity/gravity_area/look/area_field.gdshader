// The circle of a Gravity Area, projected onto the ground inside a box, so that it
// follows hills.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/gravity/shared/gravity.gdshaderinc"

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform float radius = 3.2;
// 0 when a pull starts, 1 when its ring has reached the player.
uniform float pulled = 1.0;
// Legs and trunks above this height are not painted, in meters.
uniform float grass_height = 0.35;

varying flat vec3 middle;
varying flat float half_height;

void vertex() {
	middle = MODEL_MATRIX[3].xyz;
	half_height = length(MODEL_MATRIX[1].xyz);
}

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).r;
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	vec3 world = (INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz;
	vec3 out_by = world - middle;
	vec3 facing = normalize(cross(dFdx(world), dFdy(world)));
	if (abs(out_by.y) > half_height || (out_by.y > grass_height && abs(facing.y) < 0.55)) {
		discard;
	}
	float far = length(out_by.xz) / radius;
	float angle = atan(out_by.z, out_by.x);
	vec2 round_about = vec2(cos(angle), sin(angle));
	round_about = normalize(floor(round_about * radius * 20.0) + 0.5);
	float torn = gravity_noise(round_about * 3.0 + TIME * 0.35) * 0.6 + gravity_noise(round_about * 9.0 - TIME * 0.5) * 0.4;

	// Darker toward the edge, clear around the player.
	float inside = smoothstep(1.0, 0.97, far);
	vec4 done = gravity_over(vec4(0.0), GRAVITY_DEEP * 0.35, inside * smoothstep(0.1, 1.0, far) * 0.42);
	// Streaks that run inward all the time.
	float streak = gravity_noise(round_about * 11.0 + vec2(far * 1.4 + TIME * 0.9, 3.0));
	done = gravity_over(done, GRAVITY_MID, inside * smoothstep(0.66, 0.92, streak) * smoothstep(0.25, 0.9, far) * 0.34);
	// The ring of the last pull.
	float ring = far - mix(1.0, 0.18, pulled);
	float shown = ring > 0.0 ? exp(-ring / 0.09) : smoothstep(-0.02, 0.0, ring);
	done = gravity_over(done, GRAVITY_MID * 1.3, inside * shown * (1.0 - pulled) * 0.26);
	// The edge: sharp outside, smeared inward, and broken.
	float edge = far - 0.985 + torn * 0.02;
	float line = edge > 0.0 ? smoothstep(0.012, 0.0, edge) : exp(edge / (0.016 + 0.05 * torn));
	vec4 light = gravity_heat(line * mix(0.30, 0.95, smoothstep(0.35, 0.65, torn))) * 0.55;
	done = light + done * (1.0 - light.a);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
