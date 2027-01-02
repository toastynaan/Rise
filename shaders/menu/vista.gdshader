// Everything made of stone, rock or grass in the view behind the main menu, in
// flat painted tones. The model says at every corner what it is, in its vertex
// colour: see art_source/menu_vista/shapes.py.
//   red    stone 0, rock 0.25, grass 0.5, dark (roofs, windows, wood) 0.75, glow 1
//   green  a tone of its own    blue  how open to the sky it is
//   alpha  on walls and rock: how near its top edge it is. On grass: the path
// Used by Vista.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform vec3 stone_color : source_color = vec3(0.42, 0.47, 0.74);
uniform vec3 stone_deep : source_color = vec3(0.18, 0.20, 0.46);
uniform vec3 rock_color : source_color = vec3(0.42, 0.50, 0.74);
uniform vec3 rock_deep : source_color = vec3(0.17, 0.20, 0.44);
uniform vec3 moss_color : source_color = vec3(0.45, 0.66, 0.40);
uniform vec3 moss_deep : source_color = vec3(0.15, 0.36, 0.40);
uniform vec3 path_color : source_color = vec3(0.80, 0.78, 0.92);
uniform vec3 dark_color : source_color = vec3(0.17, 0.18, 0.40);
uniform vec3 glow_color : source_color = vec3(0.62, 0.24, 1.0);
uniform vec3 glow_core : source_color = vec3(1.0, 0.78, 1.0);
// Width and height of one laid stone, in meters.
uniform vec2 stone_size = vec2(1.5, 0.9);
// What lies low is lost in the mist: gone at the first height, clear at the second.
uniform vec2 mist_height = vec2(-46.0, -14.0);
uniform vec3 mist_color : source_color = vec3(0.58, 0.70, 0.98);
// The beam lights what is near it.
uniform vec3 beam_place = vec3(25.0, 0.0, -113.5);
uniform float beam_reach = 26.0;

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Laid stones, some lighter and some darker, with joints only here and there.
vec3 lay_stones(vec3 color, vec2 wall) {
	vec2 grid = wall / stone_size;
	grid.x += 0.5 * mod(floor(grid.y), 2.0) + 0.3 * paint_hash(vec2(floor(grid.y), 3.0));
	vec2 inside = (0.5 - abs(fract(grid) - 0.5)) * stone_size;
	float own = paint_hash(floor(grid) + 17.0);
	// Most of the wall is plain paint. Single stones show in patches.
	float drawn = smoothstep(0.50, 0.68, paint_noise(wall * 0.24 + 5.0));
	color = mix(color, stone_color * 1.12, step(0.82, own) * 0.22 * drawn);
	color = mix(color, stone_deep, step(own, 0.20) * 0.22 * drawn);
	float joint = 1.0 - smoothstep(0.03, 0.03 + fwidth(wall.y) * 1.5, min(inside.x, inside.y));
	return mix(color, stone_deep * 0.8, joint * drawn * 0.7);
}

void fragment() {
	float kind = COLOR.r * 4.0;
	vec3 side = abs(facing);
	vec2 wall = side.x > side.z ? place.zy : place.xy;
	if (side.y > max(side.x, side.z)) {
		wall = place.xz;
	}
	float ragged = paint_noise(wall * 0.55) * 0.65 + paint_noise(wall * 1.9) * 0.35;
	float moss_light = hard(0.50, ragged * 0.6 + COLOR.g * 0.3 + facing.y * 0.12);
	vec3 moss = mix(moss_deep, moss_color, moss_light);
	vec3 color;
	float shine = 0.0;
	if (kind < 0.5) {
		color = mix(stone_deep, stone_color, 0.35 + 0.40 * COLOR.g + 0.25 * hard(0.5, ragged));
		color = lay_stones(color, wall);
		// Moss on everything flat, and hanging down from the edges.
		float drip = COLOR.a + (ragged - 0.5) * 0.9 + facing.y * 0.9;
		color = mix(color, moss, hard(0.88, drip));
	} else if (kind < 1.5) {
		// Strokes that run down the rock.
		float stroke_tone = paint_noise(vec2((place.x + place.z) * 0.9, place.y * 0.16));
		color = mix(rock_deep, rock_color, 0.25 + 0.45 * hard(0.52, stroke_tone) + 0.30 * COLOR.g);
		float drip = COLOR.a * 1.15 + (ragged - 0.5) * 1.1 + facing.y * 0.55;
		color = mix(color, moss, hard(0.80, drip));
	} else if (kind < 2.5) {
		float patches = paint_noise(place.xz * 0.5) * 0.6 + paint_noise(place.xz * 1.7) * 0.4;
		color = mix(moss_deep, moss_color, 0.35 + 0.35 * hard(0.48, patches) + 0.30 * hard(0.64, patches));
		float worn = COLOR.a + (patches - 0.5) * 0.8;
		color = mix(color, mix(stone_deep, path_color, 0.55), hard(0.42, worn));
		color = mix(color, path_color, hard(0.60, worn) * mix(1.0, hard(0.42, patches), 0.35));
	} else if (kind < 3.5) {
		color = dark_color * mix(0.35, 0.75 + 0.5 * COLOR.g, smoothstep(0.3, 0.9, COLOR.b));
	} else {
		// Light stands in the arch, brightest low and in the middle.
		float across = 1.0 - abs(COLOR.g * 2.0 - 1.0);
		float wave = paint_noise(vec2(place.x * 1.6, place.y * 0.5 - TIME * 0.7));
		float heat = across * 0.8 + (1.0 - COLOR.a) * 0.45 + (wave - 0.5) * 0.5;
		color = mix(glow_color * 0.55, glow_color, hard(0.45, heat));
		color = mix(color, glow_core, hard(0.95, heat) * 0.85);
		shine = 1.0;
	}
	color *= mix(0.62, 1.0, mix(1.0, COLOR.b, step(kind, 2.5)));
	vec3 off = place - beam_place;
	float near_beam = 1.0 - smoothstep(0.0, beam_reach, length(off.xz) + max(abs(off.y) - 24.0, 0.0));
	float mist = 1.0 - smoothstep(mist_height.x, mist_height.y, place.y + (ragged - 0.5) * 6.0);
	ALBEDO = mix(color, vec3(0.0), max(mist, shine));
	EMISSION = color * shine * 1.25 * (1.0 - mist) + mist_color * mist;
	EMISSION += glow_color * near_beam * near_beam * 0.34 * (0.4 + color) * (1.0 - shine) * (1.0 - mist);
	ROUGHNESS = 1.0;
}

void light() {
	float facing_sun = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.02, 0.06, facing_sun) * 0.62 + smoothstep(0.50, 0.56, facing_sun) * 0.38;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit * smoothstep(0.35, 0.65, ATTENUATION);
}
