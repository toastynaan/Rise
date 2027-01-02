// The textures that every surface of the game shares: small photo tiles, drawn
// without any smoothing. See tools/make_textures.py, which has the same order.
//
//   color *= surface(ROCK, at);           `at` is a place on the surface, in meters
//   color *= surface_side(ROCK, place, facing);    picks the side by itself
//
// A tile has no colour of its own. It only makes the colour that a surface
// already has lighter or darker, so the moods still decide how a floor looks.
global uniform sampler2DArray surfaces : filter_nearest_mipmap, repeat_enable;

const int GRASS = 0;
const int DIRT = 1;
const int EARTH = 2;
const int ROCK = 3;
const int BARK = 4;
const int BRICK = 5;
const int FLAGS = 6;
const int PLANKS = 7;
const int CLOTH = 8;
const int LEATHER = 9;
const int METAL = 10;
const int MOSS = 11;
const int SLATE = 12;
const int SNOW = 13;
const int BASALT = 14;
const int RUBBLE = 15;
const int PLASTER = 16;

// Pixels of a tile on one meter of ground or wall. One tile is 4 m wide.
const float TEXELS = 64.0;
// How strong the textures are. The player sets it, see PixelScreen.
global uniform float surface_grain;

const float SURFACE_SIZE = 4.0;

// How much lighter or darker a surface is at a place. 1 changes nothing.
vec3 surface(int layer, vec2 at) {
	vec3 raw = texture(surfaces, vec3(at / SURFACE_SIZE, float(layer))).rgb * 2.0;
	return max(mix(vec3(1.0), raw * raw, surface_grain), 0.0);
}

// The same for any side of a thing. `facing` is its normal in the same space.
vec2 surface_plane(vec3 place, vec3 facing) {
	vec3 side = abs(facing);
	if (side.y > side.x && side.y > side.z) {
		return place.xz;
	}
	if (side.x > side.z) {
		return vec2(place.z, -place.y);
	}
	return vec2(place.x, -place.y);
}

vec3 surface_side(int layer, vec3 place, vec3 facing) {
	return surface(layer, surface_plane(place, facing));
}

// The middle of the texture pixel that a place lies in. Anything worked out
// from it has the same square pixels as the tiles.
vec2 to_texel(vec2 at) {
	return (floor(at * TEXELS) + 0.5) / TEXELS;
}
