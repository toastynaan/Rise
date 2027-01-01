// The lumps the back of a Fireball breaks into. They glow for a moment, turn
// to rust, then to dark smoke that swells and comes apart. They stay in the
// air where the ball shed them. Made for a SphereMesh of radius 1.
// Used in fireball_trail.tscn. How they move is in shed.gdshaderinc.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"
#include "res://schools/fire/fireball/look/shed.gdshaderinc"

// Seconds until a lump is rust, and until it is only smoke.
uniform float rust_after = 0.07;
uniform float smoke_after = 0.24;
// How much it swells while it lives.
uniform float swell = 1.55;

varying vec3 rest;
varying flat float own;
varying flat float age;
varying flat float life;

void vertex() {
	mat4 piece = MODEL_MATRIX;
	own = INSTANCE_CUSTOM.y;
	age = now - INSTANCE_CUSTOM.x;
	life = clamp(age / INSTANCE_CUSTOM.z, 0.0, 1.0);
	float alive = step(0.0, age) * step(life, 0.999);
	rest = VERTEX + own * 17.0;
	float lump = paint_noise(rest.xy * 1.3 + rest.z * 0.9);
	float size = piece[2].x * mix(1.0, swell, 1.0 - pow(1.0 - life, 2.0)) * (0.72 + 0.56 * lump) * alive;
	float turn = own * 6.28 + age * (own - 0.5) * 7.0;
	vec3 p = VERTEX;
	p.xz = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p.xz;
	NORMAL = normalize((VIEW_MATRIX * vec4(p, 0.0)).xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = shed_place(piece, age) + p * size;
}

void fragment() {
	float grain = paint_noise(rest.xy * 2.4 + rest.z * 1.7);
	float fine = paint_noise(rest.yz * 5.0 - rest.x * 3.1);
	// Thin near the camera, so that it never hides the fight.
	float near = 1.0 - smoothstep(1.2, 3.2, length(VERTEX));
	if (grain * 0.7 + fine * 0.3 < pow(life, 1.4) * 0.98 + near - 0.1) {
		discard;
	}
	float heat = mix(0.72, 0.42, smoothstep(0.0, rust_after, age));
	heat = mix(heat, 0.0, smoothstep(rust_after, smoke_after, age));
	heat += (own - 0.5) * 0.14 * (1.0 - life);
	heat -= step(abs(grain - 0.5), 0.035) * 0.1;
	vec3 tone = fire_color(heat, 1.0);
	// Cold smoke is lit from above, in two flat tones.
	float lit = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y + (grain - 0.5) * 0.7;
	ALBEDO = tone * mix(0.72, 1.3, step(0.05, lit));
}
