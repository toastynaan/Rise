// Foliage close to the camera, which fades instead of hiding the player. See
// leaves.gdshaderinc. Used by ForestLook.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

#define NEAR_LEAVES
#include "res://shaders/leaves.gdshaderinc"
