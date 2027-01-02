// What the back of a Fireball leaves in the air: small puffs of fire that turn to smoke.
// Made for any mesh with UVs from 0 to 1. Used in fire_shed.tscn. How they move is in
// shed.gdshaderinc.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/psx/sprites.gdshaderinc"
#include "res://schools/fire/shared/shed.gdshaderinc"

uniform vec3 smoke_color : source_color = vec3(0.38, 0.33, 0.29);
// Its width, next to the size it was given.
uniform float width : hint_range(0.5, 6.0) = 3.4;
uniform float cover : hint_range(0.0, 1.0) = 0.6;

varying flat float own;
varying flat float life;

void vertex() {
	mat4 piece = MODEL_MATRIX;
	own = INSTANCE_CUSTOM.y;
	float age = now - INSTANCE_CUSTOM.x;
	life = clamp(age / INSTANCE_CUSTOM.z, 0.0, 1.0);
	float size = piece[2].x * width * (0.7 + 0.5 * own) * step(0.0, age) * step(life, 0.999);
	vec3 middle = (VIEW_MATRIX * vec4(shed_place(piece, age), 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
	VERTEX = middle + vec3((UV - vec2(0.5, 0.55)) * vec2(2.0, -2.0) * size, 0.0);
}

void fragment() {
	vec4 seen = sprite(BLAST, sprite_mirror(UV, fract(own * 7.0)), 0.16 + life * 0.84);
	vec4 done = sprite_gas(seen, fire_color(0.28 + 0.6 * seen.r * (1.0 - 0.6 * life), 1.1), smoke_color);
	// Thin near the camera, so that it never hides the fight.
	done *= cover * (1.0 - life * life) * smoothstep(1.2, 3.2, length(VERTEX));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
