// Ground that fire has burnt. It is projected onto whatever lies there, so it
// follows hills and blackens the grass. The fire eats outward from the middle
// with a glowing edge. Then it cools, and leaves char with a brown rim that
// crumbles away after a while.
// Made for a box of 2 m. Used by burnt_ground.gd.
//   MODEL_MATRIX     the box: half its width, its height, half its length
//   INSTANCE_CUSTOM  when it began, a number of its own, how long it stays hot,
//                    when it is gone (all in seconds)
//   COLOR            r: 1 for molten ground, g: how wide the hole of a ring is
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
// Set by burnt_ground.gd.
uniform sampler2D flame_noise : repeat_enable, filter_linear_mipmap;
uniform float now = 0.0;

group_uniforms Char;
uniform vec3 char_color : source_color = vec3(0.150, 0.118, 0.095);
uniform vec3 ash_color : source_color = vec3(0.36, 0.32, 0.3);
// The singed rim around it.
uniform vec3 singed_color : source_color = vec3(0.3, 0.17, 0.05);
// Steep things above this height do not get burnt, in meters.
uniform float grass_height : hint_range(0.0, 2.0) = 0.3;
uniform float char_cover : hint_range(0.0, 1.0) = 0.86;
group_uniforms Embers;
uniform vec3 ember_color : source_color = vec3(1.0, 0.26, 0.02);
uniform vec3 hot_color : source_color = vec3(1.0, 0.68, 0.16);
uniform float ember_glow : hint_range(0.0, 4.0) = 0.95;
// Seconds until the edge and the cracks have cooled.
uniform float cools_in : hint_range(0.1, 10.0) = 1.8;
// Seconds it takes to crumble away.
uniform float crumbles_in : hint_range(0.1, 10.0) = 3.0;
group_uniforms;

varying flat vec3 middle;
varying flat vec3 to_x;
varying flat vec3 to_y;
varying flat vec3 to_z;
varying flat vec4 self;
varying flat vec2 kind;
varying flat float meters;

void vertex() {
	middle = MODEL_MATRIX[3].xyz;
	to_x = MODEL_MATRIX[0].xyz / max(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), 0.0001);
	to_y = MODEL_MATRIX[1].xyz / max(dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), 0.0001);
	to_z = MODEL_MATRIX[2].xyz / max(dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz), 0.0001);
	self = INSTANCE_CUSTOM;
	kind = COLOR.rg;
	meters = length(MODEL_MATRIX[0].xyz);
}

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).r;
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	vec3 world = (INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz;
	vec3 out_by = world - middle;
	vec3 spot = vec3(dot(out_by, to_x), dot(out_by, to_y), dot(out_by, to_z));
	if (max(abs(spot.x), max(abs(spot.y), abs(spot.z))) > 1.0) {
		discard;
	}
	// Legs and rocks that stand in it stay clean. Grass does not.
	vec3 facing = normalize(cross(dFdx(world), dFdy(world)));
	if (abs(spot.y) / length(to_y) > grass_height && abs(facing.y) < 0.55) {
		discard;
	}
	float age = now - self.x;
	float hot = clamp(1.0 - (age - self.z) / cools_in, 0.0, 1.0);
	float gone = clamp((now - self.w) / crumbles_in + 1.0, 0.0, 1.0);

	// How far inside its border a point lies, in shares of its size.
	float reach = length(spot.xz);
	float rough = texture(flame_noise, world.xz * 0.31 + self.y * 7.0).b;
	float fine = texture(flame_noise, world.xz * 1.15 + self.y * 3.0).b;
	float big = texture(flame_noise, world.xz * 0.13 + self.y).r;
	// Licks of fire ran outward.
	float licks = texture(flame_noise, vec2(atan(spot.z, spot.x) * 0.48, self.y * 5.0 + reach * 0.12)).g;
	float across = reach;
	if (kind.g > 0.0) {
		across = abs(reach - 0.8 * (1.0 + kind.g) * 0.5) / (0.8 * (1.0 - kind.g) * 0.5) * 0.8;
	}
	float border = 0.8 * (1.0 - 0.6 * exp(-age * 6.0)) + (rough - 0.5) * 0.34 + (licks - 0.5) * 0.3 + (fine - 0.5) * 0.1;
	float inside = border - across - gone * (0.5 + big);
	inside *= 1.0 - smoothstep(0.7, 1.0, abs(spot.y)) * 2.0;

	float charred = smoothstep(0.0, 0.16, inside + (fine - 0.5) * 0.12);
	float singed = smoothstep(-0.16, 0.03, inside) * (1.0 - gone);
	float ash = smoothstep(0.58, 0.9, fine) * smoothstep(0.1, 0.45, inside) * 0.55;
	vec3 tone = mix(singed_color, mix(char_color, ash_color, ash), charred);
	float cover = max(singed * 0.72, charred * char_cover) * smoothstep(0.0, 0.1, age);

	// The edge glows while it eats outward, and breaks up as it cools.
	float flicker = texture(flame_noise, world.xz * 0.4 - vec2(now * 0.13, now * 0.09)).g;
	// As thin on a big mark as on a small one.
	float edge = smoothstep(-0.02, 0.02, inside * meters) * (1.0 - smoothstep(0.03, 0.11, inside * meters));
	// Only here and there, or it would be a line around the mark.
	edge *= smoothstep(1.02 - hot * 0.55, 1.3 - hot * 0.55, flicker + 0.25) * smoothstep(0.35, 0.65, fine);
	// Cracks run where two layers of noise cross.
	float vein = abs(texture(flame_noise, world.xz * 0.42 + self.y).r - texture(flame_noise, world.xz * 0.42 + self.y + 0.37).g);
	float crack = (1.0 - smoothstep(0.0, mix(0.05, 0.2, kind.r), vein)) * smoothstep(0.02, 0.2, inside);
	crack *= hot * hot * (0.55 + 0.6 * flicker);
	// A few embers live on in the char.
	float ember = smoothstep(0.93, 1.0, fine) * charred * smoothstep(0.35, 0.6, flicker) * clamp(1.0 - (age - self.z) / (cools_in * 3.0), 0.0, 1.0);
	float heat = max(max(edge * 0.9, crack), ember * 0.7);
	vec3 glow = mix(ember_color, hot_color, smoothstep(0.45, 1.0, heat * (0.6 + 0.5 * hot))) * heat * ember_glow;

	float away = 1.0 - smoothstep(45.0, 65.0, length(seen.xyz / seen.w));
	ALBEDO = (tone * cover * (1.0 - min(heat, 1.0)) + glow) * away;
	ALPHA = clamp(max(cover, heat), 0.0, 1.0) * away;
	PREMUL_ALPHA_FACTOR = 1.0;
}
