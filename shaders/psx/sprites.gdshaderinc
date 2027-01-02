// The sprites that every attack shares: an explosion and a splash, rendered from
// simulations and played as on an old console, a few pictures a second. Each school gives
// them its own colours, so fire, smoke, water and blood belong to one game.
// The pictures: assets/textures/effects.png. How they are made: tools/make_effects.py.
//
//   vec4 seen = sprite(BLAST, UV, age);          one burst, age from 0 to 1
//
//   .r  heat of a fire, or light on a liquid     .g  lit smoke, or a wet gleam
//   .a  how much it covers

global uniform sampler2DArray effects : filter_nearest_mipmap, repeat_disable;

const int BLAST = 0;
const int SPLASH = 12;
const int SPRITE_FRAMES = 12;

vec4 sprite_frame(int sheet, vec2 uv, int frame) {
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	return texture(effects, vec3(uv, float(sheet + frame))) * inside.x * inside.y;
}

vec4 sprite(int sheet, vec2 uv, float age) {
	return sprite_frame(sheet, uv, clamp(int(age * float(SPRITE_FRAMES)), 0, SPRITE_FRAMES - 1));
}

// Some are mirrored, so that no two next to each other look the same.
vec2 sprite_mirror(vec2 uv, float own) {
	return vec2(own > 0.5 ? 1.0 - uv.x : uv.x, uv.y);
}

// Burning gas: its own light, and the smoke around it in the light of the day. Gives
// colour times cover, and cover. Render with blend_premul_alpha.
// `soot` is the colour of its smoke.
vec4 sprite_gas(vec4 seen, vec3 fire, vec3 soot) {
	// Where it only just burns it is thin, or every flame would have a dark border.
	float burning = smoothstep(0.04, 0.62, seen.r);
	float cover = clamp(max(seen.a, burning), 0.0, 1.0);
	return vec4(mix(soot * (0.35 + 0.9 * seen.g) * cover, fire * max(cover, burning), burning), cover);
}
