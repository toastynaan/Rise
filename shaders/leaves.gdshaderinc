// Foliage: tree crowns, bushes and ivy. Every leaf is a real shape, and all
// leaves of a clump are lit as one soft ball, deep green below and bright
// where the sun is. LeafShapes makes the meshes:
//   UV.x   a number of its own for each leaf    UV.y   0 at its root, 1 at its tip
//   UV2.x  how high in the plant it is, 0 to 1
//   UV2.y  0 the dark middle, 1 a leaf, 2 a petal, 3 the heart of a flower
//
// Included by leaves.gdshader and leaves_near.gdshader. The near one defines
// NEAR_LEAVES first: it fades right in front of the camera, so that a tree
// never hides the fight. That costs more, so far trees do without.
#include "res://shaders/flat_noise.gdshaderinc"
#include "res://shaders/near_fade.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.10, 0.36, 0.14);
uniform vec3 mid_color : source_color = vec3(0.28, 0.58, 0.14);
uniform vec3 tip_color : source_color = vec3(0.66, 0.84, 0.22);
// How brightly it shines by itself.
uniform float shine = 0.0;
// Fully gone at the first distance from the camera, whole at the second.
uniform vec2 fade_range = vec2(3.5, 8.0);
// Where the player's feet are. Low leaves give way.
uniform vec3 walker = vec3(0.0, -100.0, 0.0);

const vec3 _PETALS[4] = {vec3(0.42, 0.16, 0.09), vec3(0.62, 0.58, 0.48), vec3(0.24, 0.32, 0.42), vec3(0.50, 0.36, 0.14)};

varying float luck;
varying float along;
varying float height;
varying float part;
varying float facing_up;
varying flat float own;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	luck = UV.x;
	along = UV.y;
	height = UV2.x;
	part = UV2.y;
	own = fract(sin(dot(foot.xz, vec2(12.9, 78.2))) * 4375.5);
	facing_up = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
	float wind = sin(TIME * 0.9 + at.x * 0.13 + at.z * 0.09) + 0.5 * sin(TIME * 2.1 + at.x * 0.6 + at.y);
	VERTEX.xz += vec2(0.05, 0.035) * wind * min(VERTEX.y * 0.25, 1.5);
	VERTEX.y += 0.05 * sin(TIME * 3.4 + luck * 40.0) * along;
#ifdef NEAR_LEAVES
	vec3 off = at - (walker + vec3(0.0, 0.7, 0.0));
	float push = 1.0 - smoothstep(0.3, 1.5, length(off));
	VERTEX += transpose(mat3(MODEL_MATRIX)) * normalize(off + vec3(0.0, 0.01, 0.0)) * push * 0.5;
#endif
}

void fragment() {
#ifdef NEAR_LEAVES
	if (!IN_SHADOW_PASS && is_too_near(length(VERTEX), fade_range, FRAGCOORD.xy)) {
		discard;
	}
#endif
	// Leaves have two sides, but a clump is lit as one ball.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float tone = (facing_up * 0.5 + 0.5) * 0.50 + height * 0.34 + (luck - 0.5) * 0.34;
	vec3 color = mix(deep_color, mid_color, smoothstep(0.18, 0.52, tone));
	color = mix(color, tip_color, smoothstep(0.55, 0.95, tone));
	// Single leaves are dry or in the shade of others.
	color *= mix(vec3(0.84, 0.94, 0.96), vec3(1.14, 1.02, 0.86), own) * mix(0.72, 1.12, along) * mix(0.74, 1.18, fract(luck * 13.7));
	if (part < 0.5) {
		color = mix(deep_color, color, 0.55) * 0.8;
	} else if (part > 1.5) {
		int kind = int(own * 3.99);
		color = part > 2.5 ? vec3(0.95, 0.70, 0.18) : _PETALS[kind] * mix(0.85, 1.1, along);
	}
	ALBEDO = color;
	EMISSION = color * shine;
	ROUGHNESS = 1.0;
	AO = mix(0.62, 1.0, smoothstep(0.1, 0.6, tone));
}

void light() {
	float facing = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	if (LIGHT_IS_DIRECTIONAL) {
		float lit = smoothstep(0.15, 1.0, facing) * mix(0.22, 1.0, ATTENUATION);
		// Leaves in front of the sun glow.
		float through = pow(clamp(dot(-LIGHT, VIEW), 0.0, 1.0), 4.0) * 0.45 * ATTENUATION;
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * (lit + through);
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * facing;
	}
}
