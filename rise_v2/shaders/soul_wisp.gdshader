// A soul in flight: a drop of pale light with a thin tail. The mesh is a
// lathe along Z. UV.y is 0 at its nose and 1 at the end of its tail.
// COLOR tints it. INSTANCE_CUSTOM x = seed, y = strength (0 to 1).
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 pale : source_color = vec3(0.9, 1.0, 0.96);
uniform vec2 near_fade = vec2(1.2, 3.0);

varying flat vec2 custom;

void vertex() {
	custom = INSTANCE_CUSTOM.xy;
	float tail = UV.y * UV.y;
	VERTEX.x += sin(TIME * 13.0 + UV.y * 7.0 + custom.x * 30.0) * 0.11 * tail;
	VERTEX.y += cos(TIME * 11.0 + UV.y * 6.0 + custom.x * 21.0) * 0.11 * tail;
}

void fragment() {
	float middle = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// Soft at its outline, bright only in the middle of its head.
	float head = 1.0 - smoothstep(0.1, 0.75, UV.y);
	float core = pow(middle, 3.0) * head;
	float near = smoothstep(near_fade.x, near_fade.y, length(VERTEX));
	float veil = smoothstep(0.05, 0.75, middle) * pow(1.0 - UV.y, 1.3);
	ALBEDO = mix(COLOR.rgb, pale, core * 0.55);
	ALPHA = clamp((0.32 * veil + 0.75 * core) * custom.y * near, 0.0, 1.0);
}
