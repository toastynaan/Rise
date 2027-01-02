// The Snowbound: a torn white sheet over dark winter clothes, and his snowboard.
//
// Per vertex:  COLOR.rgb  sRGB paint
//              COLOR.a    what it is: 0 cloth, 0.33 leather, 0.66 sheet, 1 board
//              UV         the place on the picture of the board
//              UV2        around and down the sheet
// The model and both textures come from art_source/the_snowbound/.
shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/paint.gdshaderinc"

// Distances in meters. See sheet_paint.py.
uniform sampler2D sheet : repeat_enable, filter_linear_mipmap;
uniform sampler2D board : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
const float CUT_REACH = 0.05;
const float SHADE_REACH = 0.03;
const float LINE_REACH = 0.02;

uniform float flash = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0, 1.0, 1.0);
// The cold light on his edges. Grows with his power. See RisenLook.
uniform float fire_strength = 0.0;
uniform vec3 frost_color : source_color = vec3(0.36, 0.66, 1.0);
uniform vec3 rim_color : source_color = vec3(0.45, 0.62, 1.0);
uniform float rim_strength = 0.20;
uniform vec3 shade_color : source_color = vec3(0.42, 0.60, 0.92);
uniform vec3 line_color : source_color = vec3(0.20, 0.33, 0.64);
// How much of the drawn colour is used.
uniform float paint_share = 0.66;
// The light of its own that the sheet has, so that it stays pale in the shade.
uniform float pale_glow = 0.24;
uniform vec3 shade_light : source_color = vec3(0.52, 0.72, 1.0);
uniform float ink_edge = 0.02;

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
	float is_board = step(0.83, stuff);
	float is_sheet = step(0.5, stuff) * (1.0 - is_board);
	float is_leather = step(0.17, stuff) * (1.0 - is_board) * (1.0 - is_sheet);

	vec3 color = pow(COLOR.rgb, vec3(2.2));
	if (is_sheet > 0.5) {
		vec3 drawn = texture(sheet, vec2(UV2.x, clamp(UV2.y, 0.01, 0.99))).rgb - 0.5;
		float left = drawn.r * 2.0 * CUT_REACH;
		if (left < 0.0) {
			discard;
		}
		color = mix(color, color * shade_color, below(0.0, drawn.g * 2.0 * SHADE_REACH));
		color = mix(color, line_color * 0.6, below(0.0, drawn.b * 2.0 * LINE_REACH) * 0.7);
		// A thin dark line along the torn border, and pale frayed cloth inside it.
		color = mix(color, color * 1.25 + 0.03, below(0.013, left));
		color = mix(color, line_color * 0.5, below(0.0032, left));
		if (!FRONT_FACING) {
			color *= vec3(0.16, 0.22, 0.38);
		}
	}
	if (is_board > 0.5) {
		color = texture(board, UV).rgb;
	}
	color *= paint_share / (1.0 + color * 0.35);
	ALBEDO = mix(color, flash_color, flash * 0.6);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;

	float shows = FRONT_FACING ? 1.0 : 0.0;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float from_above = 0.35 + 0.65 * clamp(dot(NORMAL, up_side) * 0.5 + 0.6, 0.0, 1.0);
	EMISSION = rim_color * hard(0.30, edge) * from_above * rim_strength * mix(1.0, 0.6, is_sheet) * shows;
	EMISSION += color * shade_light * is_sheet * pale_glow * shows;
	EMISSION += frost_color * edge * fire_strength * shows;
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
