// Things that drift in the air around the place they belong to: open books,
// splinters of marble. Each instance turns and bobs in its own time. Used by
// LibraryPiece and others for batches that nobody can touch.
shader_type spatial;
render_mode specular_disabled, cull_disabled;

#include "res://shaders/forest_light.gdshaderinc"

uniform vec3 rock_color : source_color = vec3(0.86, 0.80, 0.74);
uniform vec3 dark_color : source_color = vec3(0.40, 0.34, 0.50);
// How far they circle, how high they bob, and how fast they turn.
uniform float circle = 0.8;
uniform float bob = 0.5;
uniform float spin = 0.25;
// Above 0 the two halves move like wings.
uniform float flap = 0.0;

varying vec3 facing;

void vertex() {
	float own = float(INSTANCE_ID);
	float clock = TIME * (0.6 + 0.12 * mod(own, 4.0)) + own * 2.4;
	VERTEX.y += abs(VERTEX.x) * flap * (0.55 + 0.45 * sin(clock * 3.0));
	float angle = TIME * spin * (0.6 + 0.2 * mod(own, 5.0)) * (mod(own, 2.0) * 2.0 - 1.0);
	mat2 turn = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
	VERTEX.xz = turn * VERTEX.xz;
	NORMAL.xz = turn * NORMAL.xz;
	// The way is in the world's measure, whatever the size of the thing.
	float scale = length(MODEL_MATRIX[1].xyz);
	VERTEX += vec3(cos(clock * 0.5) * circle, sin(clock) * bob, sin(clock * 0.5) * circle) / max(scale, 0.01);
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float tone = clamp(facing.y * 0.5 + 0.55 + 0.2 * facing.x, 0.0, 1.0);
	vec3 color = mix(dark_color, rock_color, floor(tone * 4.0 + 0.5) / 4.0);
	ALBEDO = color;
	EMISSION = color * 0.08;
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5;
}
