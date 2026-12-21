// Draws the placeholder enemy body and swings its arms and legs.
//
// Used by the horde's MultiMesh, the cheap death pieces and the player.
// Per-instance data comes from the MultiMesh:
//   COLOR            the enemy's tint
//   INSTANCE_CUSTOM  x = walk phase (radians), y = swing amount (0 to 1),
//                    z = hit flash (0 to 1)
// Each vertex stores its body part in UV2.x. See MannequinSpec.Part.
shader_type spatial;

uniform float arm_pivot_height = 1.45;
uniform float leg_pivot_height = 0.8;
uniform float swing_angle = 0.75;
uniform vec3 flash_color : source_color = vec3(1.0, 0.92, 0.85);
// For a single mannequin that is not in a MultiMesh, such as the player.
uniform bool use_single_tint = false;
uniform vec3 single_tint : source_color = vec3(0.8, 0.8, 0.8);
uniform float single_flash = 0.0;

varying float flash;
varying float is_head;

void vertex() {
	int part = int(UV2.x + 0.5);
	flash = INSTANCE_CUSTOM.z;
	if (use_single_tint) {
		flash = single_flash;
	}
	is_head = float(part == 2);

	float direction = 0.0;
	float pivot = 0.0;
	if (part == 3) { direction = 1.0; pivot = arm_pivot_height; }
	if (part == 4) { direction = -1.0; pivot = arm_pivot_height; }
	if (part == 5) { direction = -1.0; pivot = leg_pivot_height; }
	if (part == 6) { direction = 1.0; pivot = leg_pivot_height; }

	float angle = sin(INSTANCE_CUSTOM.x) * direction * swing_angle * INSTANCE_CUSTOM.y;
	float c = cos(angle);
	float s = sin(angle);
	vec3 p = VERTEX;
	p.y -= pivot;
	VERTEX = vec3(p.x, p.y * c - p.z * s + pivot, p.y * s + p.z * c);
	NORMAL = vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * s, NORMAL.y * s + NORMAL.z * c);
}

void fragment() {
	vec3 tint = COLOR.rgb;
	if (use_single_tint) {
		tint = single_tint;
	}
	// A lighter head makes the facing direction easier to read in a crowd.
	tint = mix(tint, tint * 1.5 + 0.08, is_head);
	ALBEDO = mix(tint, flash_color, flash);
	EMISSION = flash_color * flash * 1.5;
	ROUGHNESS = 0.85;
}
