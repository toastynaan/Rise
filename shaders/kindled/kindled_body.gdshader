// The Kindled: black skin, bandages, and a torn cloak with a burning emblem.
//
// Per vertex:  COLOR.rgb  sRGB paint
//              COLOR.a    what it is: 0 skin, 0.33 bandage, 0.66 mantle, 1 robe
//              UV         the place on the emblem, seen flat from the front or back
//              UV2        around and down the cloth or the bandage
// The model and both textures come from art_source/the_kindled/.
//
// The colours of everything that burns are those of Fire, from the same file as
// every flame of the school. KindledLook changes them when his fire changes.
shader_type spatial;
render_mode cull_disabled;

#include "res://schools/fire/shared/flame.gdshaderinc"
#include "res://shaders/paint.gdshaderinc"

// Distances in meters. See drawing.py and cloth_paint.py.
uniform sampler2D emblem : repeat_disable, filter_linear_mipmap;
uniform sampler2D cloth : repeat_enable, filter_linear_mipmap;
const float EMBLEM_REACH = 0.045;
const float CLOTH_REACH = 0.05;
const float INK_REACH = 0.02;
// The same as TURNS in limbs.py.
const float TURNS = 9.0;

uniform float flash = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0, 0.86, 0.72);
// How brightly the emblem burns, and the glow on his edges. Both grow with his
// power. See KindledLook.
uniform float emblem_strength = 1.0;
uniform float fire_strength = 0.0;
uniform vec3 rim_color : source_color = vec3(0.45, 0.56, 0.95);
uniform float rim_strength = 0.16;
// How much of the drawn colour is used.
uniform float paint_share = 0.72;
uniform float ink_edge = 0.06;

varying vec3 up_side;

void vertex() {
	up_side = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

// 1 on the dark side of a border, sharp at any distance.
float below(float border, float value) {
	return 1.0 - hard(border, value);
}

void fragment() {
	float stuff = COLOR.a;
	float is_robe = step(0.83, stuff);
	float is_mantle = step(0.5, stuff) * (1.0 - is_robe);
	float is_cloth = max(is_robe, is_mantle);
	float is_wrap = step(0.17, stuff) * (1.0 - is_cloth);

	vec3 color = pow(COLOR.rgb, vec3(2.2));
	float inked = 0.0;
	if (is_cloth > 0.5) {
		// Around the cloth the drawing repeats, but not downward.
		vec3 drawn = texture(cloth, vec2(UV2.x, clamp(UV2.y, 0.004, 0.996))).rgb - 0.5;
		float left = mix(drawn.r, drawn.g, is_robe) * 2.0 * CLOTH_REACH;
		if (left < 0.0) {
			discard;
		}
		inked = max(below(0.0, drawn.b * 2.0 * INK_REACH) * 0.75, below(0.0035, left));
		// The torn border catches light, as frayed cloth does.
		color *= 1.0 + 0.55 * below(0.016, left);
		if (!FRONT_FACING) {
			color = color * vec3(0.30, 0.26, 0.30);
		}
	}
	if (is_wrap > 0.5) {
		// Each turn of the bandage is light above and dark where the next begins.
		float angle = UV2.x * TAU;
		float turn = UV2.y * TURNS;
		float band = fract(turn + 0.5 * sin(angle) + 0.18 * sin(angle * 2.0 + turn * 1.7));
		inked = below(0.09, band);
		color *= mix(0.72, 1.12, hard(0.42, band));
	}
	color = mix(color, color * 0.16, inked);
	color *= paint_share / (1.0 + color * 0.35);
	ALBEDO = mix(color, flash_color, flash * 0.6);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;

	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float from_above = 0.35 + 0.65 * clamp(dot(NORMAL, up_side) * 0.5 + 0.6, 0.0, 1.0);
	float shows = FRONT_FACING ? 1.0 : 0.0;
	EMISSION = rim_color * hard(0.30, edge) * from_above * rim_strength * mix(0.4, 1.0, is_cloth) * shows;
	EMISSION += warm_color * edge * fire_strength * shows;

	if (is_mantle > 0.5 && FRONT_FACING) {
		float away = (texture(emblem, UV).r - 0.5) * 2.0 * EMBLEM_REACH;
		// Heat climbs through the lines.
		float beat = 0.86 + 0.14 * sin(UV.y * 16.0 + TIME * 2.6);
		float line = below(0.0, away);
		vec3 halo = mix(warm_color, hot_color, 0.35) * exp(-max(away, 0.0) / 0.0075) * 0.34;
		ALBEDO = mix(ALBEDO, vec3(0.0), line);
		EMISSION += mix(halo, mix(hot_color, core_color, 0.75) * 1.9, line) * emblem_strength * beat;
	}
	EMISSION += flash_color * flash * 0.35;
}

// Flat light with a hard border, as on every body. See body.gdshaderinc.
void light() {
	float reach = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		reach = smoothstep(0.4, 0.6, ATTENUATION);
	}
	DIFFUSE_LIGHT += LIGHT_COLOR * smoothstep(ink_edge, ink_edge + 0.05, dot(NORMAL, LIGHT)) * reach / PI;
}
