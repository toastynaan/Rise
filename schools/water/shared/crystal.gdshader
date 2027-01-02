// Clear ice: long crystals with bright ridges, deep blue on their shaded sides, that glow
// white where they leave the ground. What lies behind shows through. For the crystals of
// FrostLook: UV.x goes across a face, UV.y from its foot to its tip. Every copy has
//   COLOR            its tint
//   INSTANCE_CUSTOM  x = seed, y = how much it glows (0 to 1)
// Used by FrostLook.crystal().
shader_type spatial;
render_mode unshaded, depth_draw_always, shadows_disabled, fog_disabled;

#include "res://shaders/paint.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
// Closer to the camera than this it starts to dissolve, in meters.
uniform float near_fade = 2.4;
// For a mesh that is not in a MultiMesh.
uniform bool is_single = false;
// How white its foot is.
uniform float foot_light : hint_range(0.0, 1.0) = 0.65;

const vec3 SUN = vec3(-0.404, 0.788, 0.465);
const vec3 NIGHT = vec3(0.006, 0.070, 0.420);
const vec3 BLUE = vec3(0.040, 0.300, 0.900);
const vec3 SKY = vec3(0.200, 0.640, 1.000);
const vec3 PALE = vec3(0.620, 0.900, 1.000);

varying vec3 meters;
varying flat float seed;
varying flat float glow;
varying flat vec3 tint;

void vertex() {
	mat3 size = mat3(MODEL_MATRIX);
	meters = VERTEX * vec3(length(size[0]), length(size[1]), length(size[2]));
	seed = is_single ? 3.0 : INSTANCE_CUSTOM.x * 17.0;
	glow = is_single ? 0.1 : INSTANCE_CUSTOM.y;
	tint = is_single ? vec3(1.0) : COLOR.rgb;
}

void fragment() {
	// Flat faces, whatever the mesh says. Each has one tone of its own.
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	face = dot(face, VIEW) < 0.0 ? -face : face;
	vec3 way = normalize((INV_VIEW_MATRIX * vec4(face, 0.0)).xyz);
	vec2 side = floor(way.xz * 4.0 + 0.5) + floor(seed);
	float own = paint_hash(side);
	float light = dot(way, SUN) * 0.5 + 0.5 + (own - 0.5) * 0.45;
	vec3 tone = mix(NIGHT, BLUE, smoothstep(0.10, 0.45, light));
	tone = mix(tone, SKY, smoothstep(0.42, 0.72, light));
	tone = mix(tone, PALE, smoothstep(0.74, 0.96, light));
	// It gets lighter toward its tip, and long flaws run up inside it.
	tone = mix(tone, SKY, smoothstep(0.35, 1.0, UV.y) * 0.55);
	float flaw = paint_noise(vec2(UV.x * 3.5 + own * 9.0 + meters.y * 0.5, meters.y * 1.1 + seed));
	tone = mix(tone, PALE, hard(0.68, flaw) * 0.55);
	tone = mix(tone, NIGHT, hard(0.72, 1.0 - flaw) * 0.35);
	// What lies behind is bent by each face in its own way.
	vec3 behind = textureLod(screen, clamp(SCREEN_UV - face.xy * vec2(0.05, -0.05), 0.002, 0.998), 0.0).rgb;
	tone = mix(tone, behind * vec3(0.50, 0.85, 1.15), 0.30 * clamp(dot(face, VIEW), 0.0, 1.0));
	// A bar of light crosses some faces at a slant.
	float slant = fract(UV.y * 1.7 + UV.x * 0.35 + own * 5.0);
	tone = mix(tone, vec3(1.0), hard(0.92, slant) * step(0.6, own) * 0.5);
	// Bright ridges, as thin far away as near.
	float ridge = min(UV.x, 1.0 - UV.x);
	float fine = fwidth(UV.x);
	// Many thin faces far away would be nothing but ridges.
	float shown = mix(0.9, 0.25, smoothstep(0.06, 0.30, fine));
	tone = mix(tone, vec3(0.85, 0.97, 1.0) * 1.15, (1.0 - smoothstep(0.0, max(fine * 1.3, 0.035), ridge)) * shown);
	// White light comes out of its foot.
	float foot = pow(clamp(1.0 - UV.y * 2.6, 0.0, 1.0), 1.6) * foot_light;
	tone = mix(tone, vec3(0.80, 0.96, 1.0) * 1.35, foot * (0.55 + 0.45 * paint_noise(vec2(UV.x * 4.0 + seed, meters.y * 2.0))));
	// Red ice keeps its light and shade, but none of the blue.
	vec3 stained = dot(tone, vec3(0.3, 0.4, 0.3)) * tint * 1.7;
	tone = mix(tone * tint, stained, smoothstep(0.0, 0.3, tint.r - tint.b));
	ALBEDO = tone * (1.0 + glow * 0.9);
	// Right before the camera it must not fill the view.
	float near = length(VERTEX);
	if (near < near_fade && fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5453) > (near - 0.8) / (near_fade - 0.8)) {
		discard;
	}
}
