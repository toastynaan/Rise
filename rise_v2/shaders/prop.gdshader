// Fences, mushrooms, lanterns and the like. They fade right in front of the
// camera. See rock.gdshaderinc.
shader_type spatial;
render_mode specular_disabled;

#define NEAR_FADE vec2(3.2, 5.6)
#include "res://shaders/rock.gdshaderinc"
