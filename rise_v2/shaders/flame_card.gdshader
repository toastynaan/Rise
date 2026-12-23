// A tongue of flame on a card that always turns to the camera, drawn from
// noise. A few sparks rise with it. Used by FlameCards for burning bodies
// and burning ground.
// INSTANCE_CUSTOM  x = seed, y = how strong it burns (0 to 1.5),
//                  z = lean along x, w = how much smoke it gives (0 to 1)
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 deep_color : source_color = vec3(0.75, 0.1, 0.02);
uniform vec3 mid_color : source_color = vec3(1.0, 0.4, 0.06);
uniform vec3 core_color : source_color = vec3(1.0, 0.85, 0.45);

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

void vertex() {
	custom = INSTANCE_CUSTOM;
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 view = INV_VIEW_MATRIX[3].xyz - origin;
	view.y = 0.0;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), view + vec3(0.0001)));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side * size.x, 0.0), vec4(0.0, size.y, 0.0, 0.0), vec4(normalize(view + vec3(0.0001)), 0.0), vec4(origin, 1.0));
}

void fragment() {
	float height = 1.0 - UV.y;
	float seed = custom.x;
	float heat = custom.y;
	float time = TIME * 1.7 + seed * 3.0;
	float low = noise(vec2(UV.x * 3.0 + seed * 9.0, height * 2.2 - time));
	float fine = noise(vec2(UV.x * 7.0 - seed * 5.0, height * 5.0 - time * 1.9));
	float wave = low * 0.65 + fine * 0.35;
	float x = (UV.x - 0.5) * 2.0 - custom.z * height * height;
	x += (low - 0.5) * 1.5 * height;
	float width = 0.75 * smoothstep(-0.1, 0.22, height) * pow(1.0 - height * 0.92, 1.4) * (0.55 + 0.9 * noise(vec2(UV.x * 4.0 + seed * 23.0, time * 0.8)));
	float body = 1.0 - smoothstep(width * 0.25, width + 0.12, abs(x));
	body *= 1.0 - smoothstep(0.45, 1.0, height + (0.55 - wave) * 0.6);
	float fire = smoothstep(0.12, 0.75, body * (0.45 + wave)) * smoothstep(0.0, 0.3, height + 0.04 - 0.35 * x * x);
	fire *= clamp(heat, 0.0, 1.0);
	float core = smoothstep(0.55, 1.0, fire) * (1.0 - height);
	vec3 color = mix(deep_color, mid_color, smoothstep(0.1, 0.6, fire));
	color = mix(color, core_color, core * 0.8) * (1.0 + 0.35 * max(heat - 1.0, 0.0));

	float spark = 0.0;
	for (int n = 0; n < 3; n++) {
		float own = hash(vec2(seed * 31.0, float(n)));
		float rise = fract(TIME * (0.45 + own * 0.5) + own * 7.0);
		vec2 place = vec2(0.5 + (own - 0.5) * 0.7 + sin(rise * 9.0 + own * 20.0) * 0.07, 0.2 + rise * 0.8);
		spark += (1.0 - smoothstep(0.012, 0.03, distance(vec2(UV.x, height), place))) * (1.0 - rise);
	}
	spark *= clamp(heat * 1.4, 0.0, 1.0);

	// Thin smoke above the tip.
	float smoke = custom.w * smoothstep(0.45, 0.7, height) * (1.0 - smoothstep(0.75, 1.0, height));
	smoke *= (1.0 - smoothstep(0.1, 0.5, abs(x))) * smoothstep(0.4, 0.8, low) * 0.3;

	float cover = clamp(fire * 0.62 + smoke, 0.0, 0.9);
	ALBEDO = color * fire * 0.95 + mid_color * 1.7 * spark + vec3(0.02) * smoke;
	ALPHA = clamp(cover + spark * 0.4, 0.0, 1.0);
	PREMUL_ALPHA_FACTOR = 1.0;
}
