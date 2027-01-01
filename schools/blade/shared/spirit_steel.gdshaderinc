// What the steel of a SpiritSword and its outline share: how it appears and
// how it goes. See spirit_sword.gd.

#include "res://shaders/paint.gdshaderinc"

// How much of it is there, from the pommel to the point. How far it has come
// apart. How white-hot it is. A number of its own.
instance uniform vec4 life = vec4(1.0, 0.0, 0.0, 0.0);

// Below 0 a point is not there. Just above 0 it is only now coming or going.
float get_presence(vec3 rest) {
	float along = (0.45 - rest.z) / 1.45;
	float grain = paint_noise(vec2(rest.z * 9.0 + life.w * 31.0, rest.x * 22.0)) * 0.7 + paint_noise(vec2(rest.z * 23.0, rest.x * 50.0 + life.w)) * 0.3;
	return min(life.x * 1.12 - along - 0.02, (grain - life.y * 1.15 + 0.05) * 0.5);
}
