// One lobe of water: it shoots up, leans the way it is thrown, and comes apart in foam.
// A wave, a splash and a spout are all clusters of these. See water_lobes.gd, which
// packs the numbers of a lobe into its instance transform:
//   MODEL_MATRIX[0]  how far its top leans, in heights
//   MODEL_MATRIX[1]  width, height (both in meters), 1 for dark water
//   MODEL_MATRIX[2]  how fast its foot moves, in m/s
//   MODEL_MATRIX[3]  where its foot is at first
//   INSTANCE_CUSTOM  when it starts, a number of its own, how long it lives
// Made for a card that is 1 wide, 1 high and stands on its lower edge.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://schools/water/shared/water.gdshaderinc"

// Set by water_lobes.gd.
uniform float now = 0.0;
// The card is this much wider than the lobe, for its teeth.
const float ROOM = 1.25;
// Meters from the camera: lowest up to the first, full size from the second.
const float LOW_WITHIN = 4.0;
const float FULL_FROM = 8.5;

varying vec2 at;
varying flat float own;
varying flat float life;
varying flat float dark;
varying flat float slim;

void vertex() {
	mat4 piece = MODEL_MATRIX;
	own = INSTANCE_CUSTOM.y;
	float age = now - INSTANCE_CUSTOM.x;
	life = clamp(age / INSTANCE_CUSTOM.z, 0.0, 1.0);
	dark = piece[1].z;
	float alive = step(0.0, age) * step(life, 0.999);
	float grown = 1.0 - pow(1.0 - min(life / 0.24, 1.0), 2.4);
	float tall = piece[1].y * mix(0.12, 1.0, grown) * (1.0 - 0.5 * smoothstep(0.55, 1.0, life)) * alive;
	float wide = piece[1].x * mix(0.75, 1.15, life) * alive;
	slim = piece[1].y / max(piece[1].x, 0.01);
	at = vec2(VERTEX.x * 2.0 * ROOM, VERTEX.y);
	vec3 foot = piece[3].xyz + piece[2].xyz * max(age, 0.0);
	vec3 to_camera = CAMERA_POSITION_WORLD - foot;
	// Close to the camera it stays low, or it hides the fight.
	float near = smoothstep(LOW_WITHIN, FULL_FROM, length(to_camera));
	tall *= mix(0.22, 1.0, near);
	wide *= mix(0.6, 1.0, near);
	vec3 side = normalize(vec3(to_camera.z, 0.0, -to_camera.x) + vec3(0.0001, 0.0, 0.0));
	vec3 place = foot + side * at.x * wide * 0.5 + (vec3(0.0, at.y, 0.0) + piece[0].xyz * at.y * at.y) * tall;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	NORMAL = vec3(0.0, 0.0, 1.0);
	VERTEX = place;
}

// Half the width of a lobe at a height: a fat dome. Only its teeth are pointed.
float outline(float y) {
	return (0.70 + 0.62 * y * (1.0 - y)) * sqrt(max(1.0 - y * y * y * y, 0.0));
}

void fragment() {
	float y = at.y;
	float bent = own * 2.0 - 1.0;
	float other = fract(own * 7.31);
	float x = at.x - bent * 0.36 * y * y;
	float shaded = own > 0.5 ? 1.0 : -1.0;
	float moving = now * 1.5 + own * 20.0;
	float torn = smoothstep(0.52, 1.0, life);
	// Teeth that point up, long ones and short ones. Its sides stay nearly whole.
	float teeth = paint_noise(vec2(x * 5.0 + own * 31.0, y * 1.5 * slim - moving));
	float fine = paint_noise(vec2(x * 12.0 + own * 17.0, y * 3.4 * slim - moving * 1.6));
	float edge = outline(y) - abs(x) - (teeth * 0.30 + fine * 0.14) * mix(0.12, 1.0, smoothstep(0.45, 1.0, y));
	// Its two sides swell differently, and its foot is torn too.
	float swell = paint_noise(vec2(own * 40.0 + (x > 0.0 ? 7.0 : 0.0), y * 2.6 - moving * 0.35));
	edge += (swell - 0.55) * 0.42 * smoothstep(0.0, 0.25, abs(x));
	edge = min(edge, (y + 0.01 - 0.13 * paint_noise(vec2(x * 4.0 + own * 23.0, moving * 0.6))) * 1.6);
	float holes = paint_noise(vec2(x * 3.2 + own * 9.0, y * 2.2 * slim - moving * 0.7));
	edge = min(edge, (1.02 - torn * 1.25 - holes * 0.75) * 0.9);
	if (edge < 0.0) {
		discard;
	}
	// Inside: blue, a deep crescent along one side, a bright heart high up, and a
	// smaller lobe in front of it.
	vec3 tone = water_blue(dark);
	float side = x * shaded / max(outline(y), 0.05);
	tone = mix(tone, water_deep(dark), hard(0.0, side - 0.16 - 0.3 * y + (fine - 0.5) * 0.22));
	float heart = 1.0 - length((vec2(x + 0.14 * shaded, y - mix(0.42, 0.62, other))) / vec2(0.36, 0.27)) + (teeth - 0.5) * 0.5;
	tone = mix(tone, water_cyan(dark), hard(0.0, heart));
	float low = clamp(y / 0.52, 0.0, 1.0);
	float small = outline(low) * mix(0.22, 0.66, other) - abs(x - (other - 0.35) * 0.55 * shaded + 0.14 * shaded * low) + (swell - 0.5) * 0.2;
	tone = mix(tone, water_deep(dark), hard(0.0, small) * step(y, 0.52));
	tone = mix(tone, mix(water_blue(dark), water_cyan(dark), 0.35), hard(0.10, small + (fine - 0.5) * 0.08) * step(y, 0.52));
	tone = mix(tone, water_violet(dark), hard(0.0, 0.10 + 0.08 * teeth - y));
	// Foam: a thick band that is widest at the top and on the lit side.
	float band = 0.02 + 0.15 * y * y + 0.26 * holes * holes * (shaded * x < 0.0 ? 1.0 : 0.45) + torn * 0.5;
	tone = mix(water_pale(dark), tone, hard(band, edge));
	tone = mix(water_foam(dark) * WATER_SHINE, tone, hard(band * 0.70, edge));
	ALBEDO = tone;
}
