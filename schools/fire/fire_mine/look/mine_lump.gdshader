// The lump of a Fire Mine: dark coal with glowing cracks that beat. Used by
// mine_look.gd.
shader_type spatial;
render_mode unshaded, fog_disabled;

#include "res://schools/fire/shared/fire_color.gdshaderinc"

uniform sampler2D flame_noise : repeat_enable, filter_linear_mipmap;
instance uniform float heat = 0.0;
instance uniform float own = 0.0;

varying vec3 spot;

void vertex() {
	spot = VERTEX;
	// Not a ball, a lump.
	VERTEX *= 1.0 + (texture(flame_noise, VERTEX.xz * 0.5 + VERTEX.y * 0.3 + own).r - 0.5) * 0.45;
}

void fragment() {
	// Three pictures of the same noise, one from each side.
	vec3 facing = normalize(abs(spot) + 0.001);
	vec2 flat_spot = facing.y > max(facing.x, facing.z) ? spot.xz : (facing.x > facing.z ? spot.zy : spot.xy);
	float vein = abs(texture(flame_noise, flat_spot * 0.75 + own).r - texture(flame_noise, flat_spot * 0.75 + own + 0.37).g);
	float beat = 0.5 + 0.5 * sin(TIME * mix(5.0, 22.0, heat) + own * 20.0);
	float crack = 1.0 - smoothstep(0.02, mix(0.13, 0.42, heat), vein);
	float warmth = max(crack * mix(0.72, 1.0, beat), heat * 0.55);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float flake = texture(flame_noise, flat_spot * 1.6 + own).b;
	vec3 coal = mix(vec3(0.018, 0.012, 0.011), vec3(0.075, 0.052, 0.045), smoothstep(0.45, 0.75, flake));
	ALBEDO = mix(coal, fire_color(warmth, 1.6), smoothstep(0.4, 0.55, warmth)) + vec3(0.5, 0.12, 0.01) * rim * mix(0.25, 1.0, heat);
}
