// The fire itself: a flame on a card that turns to the camera. Noise flows up
// through it, bends it and tears its edge, so no two look the same and none
// stands still. Yellow at the foot, orange, then torn red tips.
// The Flame Wave, the Fire Ring, the round fires of the Flame Trail and the
// Fireburst are made of these. The cards come from flame_meshes.gd.
//
// Render with blend_premul_alpha. Use it like this:
//   vertex:    VERTEX = flame_corner(UV, foot, wide, tall, lean, ...);
//   fragment:  vec4 fire = flame(UV, size, own, time, burnt);
//              ALBEDO = fire.rgb; ALPHA = fire.a; PREMUL_ALPHA_FACTOR = 1.0;

// Set by FlameMeshes.make_paint(). Red and green bend the flame, blue tears it.
uniform sampler2D flame_noise : repeat_enable, filter_linear_mipmap;

const float FLAME_TEXELS = 32.0;
const float FLAME_RATE = 18.0;

group_uniforms Flame;
uniform vec3 core_color : source_color = vec3(1.0, 0.80, 0.40);
uniform vec3 hot_color : source_color = vec3(1.0, 0.52, 0.12);
uniform vec3 warm_color : source_color = vec3(0.86, 0.24, 0.045);
uniform vec3 tip_color : source_color = vec3(0.42, 0.055, 0.02);
uniform float flame_glow : hint_range(0.5, 4.0) = 1.3;
// How fast the fire rises, in m/s, how far it is bent and how much it is torn.
uniform float flame_rise : hint_range(0.0, 8.0) = 2.6;
uniform float flame_bend : hint_range(0.0, 3.0) = 0.95;
uniform float flame_torn : hint_range(0.0, 3.0) = 1.25;
group_uniforms;

// A corner of a card. `wide` is half its width and `tall` its height, in
// meters. `lean` is how far the tip goes aside for each meter of height.
vec3 flame_corner(vec2 uv, vec3 foot, float wide, float tall, vec3 lean, vec3 camera, vec3 camera_up) {
	vec3 toward = normalize(camera - foot);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), toward));
	// From high above, an upright card would be a thin line.
	vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), camera_up, 0.55));
	float high = 1.0 - uv.y;
	vec3 corner = foot + side * (uv.x * 2.0 - 1.0) * wide + (up * (high - 0.07) + lean * high * high) * tall;
	// A little nearer to the camera, so that a slope does not cut its foot.
	return corner + toward * 0.25;
}

// `size` is half the width and the height of the card in meters, `own` a
// number of its own, `burnt` goes from 0 to 1 as it dies.
vec4 flame(vec2 uv, vec2 size, float own, float time, float burnt) {
	// Square pixels of about 3 cm, and a few pictures a second, like the other sprites.
	vec2 cells = max(floor(size * vec2(2.0, 1.0) * FLAME_TEXELS), vec2(6.0));
	uv = (floor(uv * cells) + 0.5) / cells;
	time = floor(time * FLAME_RATE) / FLAME_RATE;
	float x = uv.x * 2.0 - 1.0;
	float y = 1.0 - uv.y;
	vec2 spot = vec2(x * size.x, y * size.y) + own * vec2(37.0, 53.0);
	// Big slow swirls carry the small fast ones.
	vec2 swirl = texture(flame_noise, spot * 0.2 - vec2(0.0, time * flame_rise * 0.2)).rg - 0.5;
	vec2 lick = texture(flame_noise, spot * 0.46 + swirl * 0.35 - vec2(0.0, time * flame_rise * 0.52)).gr - 0.5;
	vec2 bent = (swirl * 1.2 + lick * 0.7) * flame_bend * (0.15 + y);
	float tear = texture(flame_noise, (spot + bent * 0.7) * vec2(0.5, 0.33) - vec2(0.0, time * flame_rise * 0.42)).b;

	float across = x + bent.x;
	float up = y + bent.y * 0.35;
	float room = 0.62 * smoothstep(-0.1, 0.16, up) * pow(clamp(1.0 - up, 0.0, 1.0), 0.6);
	float body = 1.0 - abs(across) / max(room, 0.001);
	float heat = min(body, 0.75) * 0.85 + 0.38 + (tear - 0.5) * flame_torn * (0.45 + up) - up * 0.62;
	// It goes out from its foot, so what is left rises off the ground in rags.
	heat -= burnt * (0.75 + 0.7 * (1.0 - y)) ;
	// Never cut off by the border of its card.
	heat -= smoothstep(0.72, 1.0, abs(x)) * 1.5 + smoothstep(0.82, 1.0, y) * 1.5 + (1.0 - smoothstep(0.0, 0.07, y)) * 0.5;

	// Only the tips have a red edge. Lower down the edge is soft and as bright as
	// the fire behind it, so that neighbours melt into one body.
	float tip = clamp(smoothstep(0.3, 0.85, up) + burnt * 0.8, 0.0, 1.0);
	float cover = smoothstep(0.0, mix(0.34, 0.12, tip), heat);
	float warmth = heat + (0.3 - up) * 0.6;
	vec3 tone = mix(warm_color * 1.25, tip_color, tip);
	tone = mix(tone, warm_color * 1.3, smoothstep(0.1, 0.3, heat));
	tone = mix(tone, hot_color * flame_glow, smoothstep(0.42, 0.8, warmth));
	tone = mix(tone, core_color * flame_glow, smoothstep(0.90, 1.25, warmth));
	return vec4(tone * cover, cover * mix(0.72, 0.9, tip));
}

// Flames are see-through, so the far ones have to be painted first. Around a
// circle that depends on the camera: this gives the place, from 0 to `count`,
// that the card number `order` takes. `far` is the angle that is furthest away.
float flame_slot(float order, float count, float far) {
	float aside = ceil(order * 0.5) * (mod(order, 2.0) < 0.5 ? -1.0 : 1.0);
	return mod(floor(far / TAU * count + 0.5) + aside, count);
}

// Three numbers from 0 to 1 that always belong to the same flame.
vec3 flame_luck(float slot, float row) {
	vec3 seed = fract(vec3(slot * 0.1031 + row * 0.37 + 0.13) * vec3(1.0, 1.713, 2.391));
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.xxy + seed.yzz) * seed.zyx);
}

// 1 right in front of the camera, where a flame would hide the fight.
float flame_closeness(float away) {
	return 1.0 - smoothstep(2.6, 6.2, away);
}
