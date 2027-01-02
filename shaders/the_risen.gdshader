// The clothes and the bones of the Risen.
//
// Colours come from the model: COLOR.rgb is sRGB, COLOR.a says what the face
// is made of (0 cloth, 0.33 rubber, 0.66 bone, 1 metal). See
// art_source/the_risen_crewneck/palette.py.
//
// UV is the place on the textures, in meters. Folds are half soft and half
// crisp: a facet of its own for each triangle looks like cut glass.
shader_type spatial;

#include "res://shaders/psx/surface.gdshaderinc"

uniform float flash = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0, 0.86, 0.72);
// The edge of light that keeps a black sweater readable in a dark forest.
uniform vec3 rim_color : source_color = vec3(0.66, 0.72, 0.90);
uniform float rim_strength = 0.10;
// The light of their own that bone and shoes have.
uniform float pale_glow = 0.16;
// His own fire on the edges. Grows with his power. See RisenLook.
uniform vec3 fire_color : source_color = vec3(1.0, 0.36, 0.07);
uniform float fire_strength = 0.0;
// How much of the drawn colour is used.
uniform float paint = 0.52;
// How far light wraps around a facet that is turned away from it.
uniform float wrap = 0.12;

varying vec3 up_side;

void vertex() {
	up_side = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

void fragment() {
	vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	facet = dot(facet, VIEW) < 0.0 ? -facet : facet;
	NORMAL = normalize(mix(NORMAL, facet, 0.45));

	float stuff = COLOR.a;
	float is_metal = smoothstep(0.80, 0.95, stuff);
	float is_bone = smoothstep(0.45, 0.60, stuff) * (1.0 - is_metal);
	float is_rubber = smoothstep(0.15, 0.30, stuff) * (1.0 - smoothstep(0.38, 0.50, stuff));

	vec3 color = pow(COLOR.rgb, vec3(2.2));
	// The floors are lit hot. Without this, black cloth turns grey and bone
	// burns out to white.
	color *= paint / (1.0 + color * 0.35);
	vec3 knit = surface(CLOTH, UV * 2.0) * mix(vec3(1.0), surface(PLASTER, UV * 1.2), 0.4);
	vec3 old_bone = mix(vec3(1.0), surface(PLASTER, UV * 2.0), 0.6);
	color *= mix(mix(knit, old_bone, is_bone), mix(vec3(1.0), surface(LEATHER, UV * 2.0), 0.5), max(is_rubber, is_metal));
	ALBEDO = mix(color, flash_color, flash * 0.6);
	ROUGHNESS = 0.95 - is_bone * 0.25 - is_rubber * 0.35 - is_metal * 0.65;
	SPECULAR = 0.15 + is_bone * 0.2 + is_rubber * 0.25 + is_metal * 0.35;

	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float from_above = 0.35 + 0.65 * clamp(dot(NORMAL, up_side) * 0.5 + 0.6, 0.0, 1.0);
	float cloth = 1.0 - max(is_bone, is_rubber) * 0.6;
	EMISSION = rim_color * edge * from_above * rim_strength * cloth;
	// Skull, hands and shoes can always be found, even in the shade of a tree.
	EMISSION += color * max(is_bone, is_rubber) * pale_glow;
	EMISSION += fire_color * edge * fire_strength;
	EMISSION += flash_color * flash * 0.35;
}

void light() {
	float facing = clamp((dot(NORMAL, LIGHT) + wrap) / (1.0 + wrap), 0.0, 1.0);
	DIFFUSE_LIGHT += facing * ATTENUATION * LIGHT_COLOR / PI;
	vec3 half_way = normalize(LIGHT + VIEW);
	float shine = pow(clamp(dot(NORMAL, half_way), 0.0, 1.0), mix(90.0, 6.0, ROUGHNESS));
	// Cloth has next to none, so black stays black in the light.
	float polish = (1.0 - ROUGHNESS) * (1.0 - ROUGHNESS);
	SPECULAR_LIGHT += shine * polish * SPECULAR_AMOUNT * ATTENUATION * LIGHT_COLOR / PI;
}
