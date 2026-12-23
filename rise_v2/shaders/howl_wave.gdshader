// One wave of a howl: a curved wall of cold breath, brightest at its front
// foot. Drawn by HowlWave.
// UV.x runs along the bend, UV.y from the foot up.
// INSTANCE_CUSTOM  x = seed, y = strength, z = 1 if it goes all round
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 deep : source_color = vec3(0.4, 0.68, 0.9);
uniform vec3 pale : source_color = vec3(0.93, 0.98, 1.0);

varying flat vec4 custom;

void vertex() {
	custom = INSTANCE_CUSTOM;
}

void fragment() {
	float ends = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x);
	ends = mix(ends, 1.0, custom.z);
	float streak = 0.5 + 0.5 * sin(UV.x * (40.0 + custom.z * 90.0) + custom.x * 30.0 + UV.y * 5.0 - TIME * 9.0);
	float high = pow(1.0 - UV.y, 1.7) * smoothstep(0.0, 0.05, UV.y);
	ALBEDO = mix(deep, pale, high);
	ALPHA = ends * high * (0.45 + 0.4 * streak) * custom.y;
}
