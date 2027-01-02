// Frozen floor: rime, clear ice or deep snow. It is projected onto the ground, so that
// it follows hills. Made for a box of 2 m. Used by IceSheetsView.
// INSTANCE_CUSTOM  x = seed, y = how solid it is (0 to 1),
//                  z = 0 for rime, 1 for ice, 2 for snow,
//                  w = how far it has grown (0 to 1)
shader_type spatial;
render_mode blend_premul_alpha, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"
#include "res://schools/water/shared/on_ground.gdshaderinc"

// Half the height of the box. As in ice_sheets_view.gd.
const float DEEP = 1.0;

varying flat vec4 custom;
varying flat float size;
// The box of this sheet. In fragment(), MODEL_MATRIX is that of the whole batch.
varying flat vec3 box_x;
varying flat vec3 box_y;
varying flat vec3 box_z;
varying flat vec3 middle;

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
	size = length(MODEL_MATRIX[0].xyz);
	box_x = MODEL_MATRIX[0].xyz / size;
	box_y = MODEL_MATRIX[1].xyz;
	box_z = MODEL_MATRIX[2].xyz / size;
	middle = MODEL_MATRIX[3].xyz;
}

void fragment() {
	vec3 world;
	mat4 box = mat4(vec4(box_x, 0.0), vec4(box_y, 0.0), vec4(box_z, 0.0), vec4(middle, 1.0));
	vec3 found = get_spot(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, box, world);
	if (!is_on_ground(found, world, DEEP)) {
		discard;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec2 place = world.xz;
	vec2 at = found.xz / size;
	float reach = length(at) / max(custom.w, 0.01);
	vec2 spot = place + custom.x * 13.0;
	float rough = noise(spot * 1.9) * 0.6 + noise(spot * 6.0) * 0.4;
	float crystal = cells(spot * 1.1);
	vec2 bent = spot + vec2(rough, noise(spot * 3.0 + 9.0)) * 0.5;
	float needle = 1.0 - cells(bent * vec2(5.5, 2.4)) / 0.3;
	// The rim stands out in points, as frost grows.
	float border = reach + (rough - 0.5) * 0.3 - cells(at * 5.0 + custom.x) * 0.16;
	float inside = hard(0.0, 0.84 - border) * step(0.01, custom.w);
	float rim = hard(0.0, border - 0.7);
	vec3 ink = vec3(0.045, 0.16, 0.33);
	vec3 deep = vec3(0.12, 0.42, 0.68);
	vec3 mid = vec3(0.42, 0.78, 0.95);
	vec3 white = vec3(0.92, 0.985, 1.0);
	vec3 color;
	float solid;
	if (custom.z < 0.5) {
		// Rime: a thin veil with needles in it.
		float lines = hard(0.45, needle * smoothstep(0.3, 0.6, rough) + 0.1);
		color = mix(mid, white, max(lines, rim));
		solid = mix(0.34, 0.85, max(lines, rim * 0.8));
	} else if (custom.z < 1.5) {
		// Ice: dark plates with pale cracks and a long gleam.
		float crack = 1.0 - hard(0.045, crystal);
		color = mix(deep, mix(deep, mid, 0.6), hard(0.5, noise(spot * 0.9)));
		float gleam = hard(0.8, sin((spot.x + spot.y * 0.6) * 1.5) * 0.5 + 0.5) * step(0.35, rough);
		color = mix(color, mid, max(gleam, rim));
		color = mix(color, white, max(crack, rim * hard(0.5, needle)));
		solid = 0.86;
	} else {
		// Snow: white with blue hollows.
		float drift = noise(spot * 1.2) * 0.6 + noise(spot * 4.0) * 0.4;
		color = mix(mix(mid, white, 0.45), white, hard(0.42, drift));
		solid = 0.96;
	}
	// An ink line where the frost ends.
	color = mix(color, ink, hard(0.0, border - 0.81));
	float alpha = inside * solid * clamp(custom.y, 0.0, 1.0);
	vec4 done = vec4(color * alpha, alpha);
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
