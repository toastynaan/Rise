// The blast of everything in Fire: a ball of rolling fire. It swells, cools from pale
// to red, and comes apart in rags of dark smoke. `burst` goes from 0 to 1.
// Made for a SphereMesh of radius 1. Used in fire_blast.tscn.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://schools/fire/shared/plates.gdshaderinc"
#include "res://schools/fire/shared/fire_color.gdshaderinc"

uniform float glow : hint_range(0.5, 3.0) = 1.2;
uniform float plate_size : hint_range(0.1, 2.0) = 0.42;
// How far its lumps bulge out, in widths of the blast.
uniform float flight : hint_range(0.0, 2.0) = 0.24;
instance uniform float seed = 0.0;
instance uniform float burst = 0.0;

varying vec3 rest;

vec3 to_plates(vec3 p) {
	return (bend_cracks(p) + seed * vec3(7.0, 3.0, 5.0)) / plate_size;
}

void vertex() {
	rest = VERTEX;
	vec2 plate = find_plate(to_plates(rest));
	float swell = mix(0.25, 0.78, 1.0 - pow(1.0 - burst, 3.0));
	VERTEX *= swell + flight * (plate.y - 0.35) * (0.35 + burst);
}

void fragment() {
	// The fire rolls upward while it burns.
	vec2 lump = find_plate(to_plates(rest - vec3(0.0, burst * 0.9, 0.0)));
	float fine = lump_noise(rest * 9.0 - vec3(0.0, burst * 5.0, seed));
	// Thin near the camera: a blast in the player's face must not hide the fight.
	float near = 1.0 - smoothstep(1.5, 4.0, length(VERTEX));
	float left = lump.y * 0.65 + fine * 0.35 - pow(burst, 1.6) * 0.95;
	if (left < 0.0 || fine < near) {
		discard;
	}
	float heat = 1.02 - burst * 1.25 + (lump.y - 0.5) * 0.75 + (fine - 0.5) * 0.25;
	heat -= (1.0 - smoothstep(0.0, 0.22, lump.x)) * 0.16;
	if (!FRONT_FACING) {
		heat = 0.60 - burst * 0.5;
	}
	ALBEDO = fire_color(heat, glow);
}
