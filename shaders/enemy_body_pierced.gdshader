// The body of the dead, which may have a burnt hole through its chest. The same as
// enemy_body.gdshader otherwise. It also draws the inside of the body, which is what
// one sees in the hole. Used by Ragdoll and GibSim.
shader_type spatial;
render_mode cull_disabled;

#define INK
#define PIERCED
#include "res://shaders/body.gdshaderinc"
