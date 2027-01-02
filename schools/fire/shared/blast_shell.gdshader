// The blast of everything in Fire: a card that turns to the camera, and on it an
// explosion that swells, cools and turns to smoke. `burst` goes from 0 to 1.
// Made for FlameMeshes.single(). Used in fire_blast.tscn.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/psx/sprites.gdshaderinc"
#include "res://schools/fire/shared/fire_color.gdshaderinc"

uniform float glow : hint_range(0.5, 3.0) = 1.3;
uniform vec3 smoke_color : source_color = vec3(0.40, 0.35, 0.30);
instance uniform float seed = 0.0;
instance uniform float burst = 0.0;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 middle = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	// In front of the bodies in it, and its foot not cut off by the ground.
	middle *= 1.0 - min(size * 0.55 / max(length(middle), 1.0), 0.4);
	vec2 corner = (UV - vec2(0.5, 0.60)) * vec2(2.0, -2.0) * size * 1.5;
	MODELVIEW_MATRIX = mat4(1.0);
	VERTEX = middle + vec3(corner, 0.0);
}

void fragment() {
	vec4 seen = sprite(BLAST, sprite_mirror(UV, fract(seed * 7.0)), burst);
	float heat = 0.16 + (0.58 * seen.r + 0.24 * seen.g) * mix(1.1, 0.75, smoothstep(0.1, 0.5, burst));
	vec4 done = sprite_gas(seen, fire_color(heat, glow), smoke_color);
	done *= mix(1.0, 0.62, smoothstep(0.35, 0.6, burst)) * (1.0 - smoothstep(0.55, 1.0, burst));
	// Thin near the camera: a blast in the player's face must not hide the fight.
	done *= smoothstep(1.5, 4.0, length(VERTEX));
	ALBEDO = done.rgb;
	ALPHA = done.a;
	PREMUL_ALPHA_FACTOR = 1.0;
}
