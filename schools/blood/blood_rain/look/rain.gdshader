// One falling streak of Blood Rain, or the splash it makes on the ground. A streak
// is thin and glowing with a bright, heavy tip at its lower end, like a drop that
// draws a line down the air. Made for a QuadMesh of 1 m. See rain_streaks.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://schools/blood/shared/blood.gdshaderinc"

// What the instance transform carries:
//   MODEL_MATRIX[0]  height it falls from, its speed, its length
//   MODEL_MATRIX[1]  half its width, radius of its splash, 1 for hard blood
//   MODEL_MATRIX[3]  where it lands
//   INSTANCE_CUSTOM  when it starts, a number of its own
uniform float now = 0.0;

const float SPLASH_TIME = 0.22;
// Closer to the camera than this it gets thinner, so that it never fills the view.
const float NEAR = 5.0;

varying flat float own;
varying flat float splash;
varying flat float half_width;
varying flat float reach;
varying flat float is_hard;

void vertex() {
	float age = now - INSTANCE_CUSTOM.x;
	own = INSTANCE_CUSTOM.y;
	float height = MODEL_MATRIX[0].x;
	float speed = MODEL_MATRIX[0].y;
	reach = MODEL_MATRIX[0].z;
	is_hard = MODEL_MATRIX[1].z;
	vec3 land = MODEL_MATRIX[3].xyz;
	float falls = height / speed;
	splash = (age - falls) / SPLASH_TIME;
	vec3 to_camera = CAMERA_POSITION_WORLD - land;
	float near = smoothstep(1.0, NEAR, length(to_camera.xz));
	half_width = MODEL_MATRIX[1].x * near;
	vec3 place;
	if (splash < 0.0) {
		float tip = height - age * speed;
		// It comes out of the cloud bit by bit.
		float top = min(tip + reach, height);
		vec3 side = normalize(vec3(to_camera.z, 0.0, -to_camera.x) + vec3(0.0001, 0.0, 0.0));
		float over = half_width * 3.4;
		place = land + side * VERTEX.x * 2.0 * half_width * 4.0;
		place.y = land.y + mix(tip - over, top, VERTEX.y + 0.5);
		reach = top - tip + over;
	} else {
		float size = MODEL_MATRIX[1].y * mix(0.3, 1.0, sqrt(clamp(splash, 0.0, 1.0)));
		place = land + vec3(VERTEX.x, 0.0, VERTEX.y) * 2.0 * size + vec3(0.0, 0.07, 0.0);
		reach = size;
	}
	if (age < 0.0 || splash > 1.0) {
		place = vec3(0.0, -10000.0, 0.0);
	}
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = place;
}

void fragment() {
	vec4 done;
	if (splash < 0.0) {
		float up = (1.0 - UV.y) * reach;
		float across = abs(UV.x * 2.0 - 1.0) * half_width * 4.0;
		// A heavy drop in front, a line behind it that gets thinner.
		float drop = half_width * 1.9;
		float tip = drop - length(vec2(across, (up - drop * 1.8) * mix(0.62, 0.3, step(drop * 1.8, up))));
		float line = half_width * mix(1.0, 0.25, up / max(reach, 0.01)) * (0.8 + 0.5 * paint_noise(vec2(up * 4.0, own * 30.0)));
		float edge = max(tip, mix(-1.0, line - across, step(drop * 1.8, up)));
		float heat = 1.0 - smoothstep(0.0, 0.55, up / max(reach, 0.01));
		vec3 tone = mix(BLOOD_RED * 1.3, BLOOD_HOT * BLOOD_SHINE, hard(0.2, heat - 0.12 * own));
		tone = mix(tone, BLOOD_WHITE * BLOOD_SHINE, hard(half_width * mix(0.9, 0.35, is_hard), edge) * hard(0.45, heat));
		float inside = hard(0.0, edge);
		float lined = hard(-half_width * 0.55 - 0.004, edge);
		float fade = smoothstep(reach, reach * 0.55, up);
		vec3 light = BLOOD_HOT * 0.4 * heat * exp(-max(-edge, 0.0) / max(half_width * 1.2, 0.001)) * (1.0 - lined);
		light *= smoothstep(half_width * 4.0, half_width * 2.5, across) * smoothstep(0.0, half_width, up);
		done = vec4(mix(BLOOD_INK, tone, inside) * lined + light, lined) * fade;
	} else {
		vec2 at = (UV * 2.0 - 1.0) * reach;
		float angle = atan(at.y, at.x);
		float away = length(at);
		float spikes = 0.62 + 0.36 * paint_noise(vec2(cos(angle), sin(angle)) * 3.0 + own * 20.0);
		float edge = reach * spikes - away;
		edge = min(edge, away - reach * (splash * 1.1 - 0.25));
		done = blood_flat(edge, at + own * 9.0, 0.02, 0.0, 0.15 * (1.0 - splash));
	}
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
