// A warning on the ground, as if it was scorched into it: uneven inside, with
// the same pixels as the ground below. Used by Telegraph.
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

#include "res://shaders/psx/surface.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0);
// How uneven it is. A rim is nearly whole.
uniform float worn = 1.0;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float grain = surface(EARTH, place.xz).g;
	ALBEDO = color.rgb * mix(1.0, clamp(grain, 0.6, 1.4), worn * 0.5);
	ALPHA = color.a * mix(1.0, smoothstep(0.35, 1.25, grain), worn);
}
