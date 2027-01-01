// The blast of a Fireball: a shell of the same glowing plates. It swells, the
// cracks open, and the plates fly apart one by one. `burst` goes from 0 to 1.
// Made for a SphereMesh of radius 1. Used in fireball_impact.tscn.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://schools/fire/fireball/look/plates.gdshaderinc"

group_uniforms Colors;
uniform vec3 white_hot : source_color = vec3(1.0, 0.95, 0.5);
uniform vec3 hot : source_color = vec3(1.0, 0.74, 0.13);
uniform vec3 warm : source_color = vec3(1.0, 0.4, 0.03);
uniform vec3 cooling : source_color = vec3(0.68, 0.14, 0.02);
uniform vec3 soot : source_color = vec3(0.2, 0.07, 0.06);
uniform float glow : hint_range(0.5, 3.0) = 1.5;
group_uniforms;
uniform float plate_size : hint_range(0.1, 2.0) = 0.42;
// How far the plates fly out, in widths of the blast.
uniform float flight : hint_range(0.0, 2.0) = 0.55;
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
	VERTEX *= swell + flight * plate.y * burst * burst;
}

void fragment() {
	vec2 plate = find_plate(to_plates(rest));
	// The cracks open, and the plates burn away from their borders.
	float left = plate.x - burst * burst * (0.55 + 0.9 * plate.y);
	// Thin near the camera: a blast in the player's face must not hide the fight.
	float near = 1.0 - smoothstep(1.5, 4.0, length(VERTEX));
	if (left < 0.0 || plate.y < near) {
		discard;
	}
	float heat = 1.12 - burst * 1.15 + (plate.y - 0.5) * 0.4 + smoothstep(0.0, 0.3, left) * 0.12;
	heat -= (1.0 - smoothstep(0.05, 0.07, left)) * 0.3;
	if (!FRONT_FACING) {
		heat = 0.72 - burst * 0.6;
	}
	vec3 tone = mix(soot, cooling, smoothstep(0.1, 0.17, heat));
	tone = mix(tone, warm, smoothstep(0.3, 0.4, heat));
	tone = mix(tone, hot * mix(1.0, glow, 0.5), smoothstep(0.5, 0.64, heat));
	ALBEDO = mix(tone, white_hot * glow, smoothstep(0.74, 0.92, heat));
}
