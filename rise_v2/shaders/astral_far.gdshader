// Islands far away in the night: two flat tones that fade into the haze with
// distance and with depth. They bob slowly, each in its own time. Used by
// FarIsles.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec3 haze_color : source_color = vec3(0.36, 0.25, 0.56);
uniform vec3 shade_color : source_color = vec3(0.05, 0.04, 0.14);
uniform vec3 light_color : source_color = vec3(0.6, 0.56, 0.68);
uniform vec3 light_way = vec3(0.4, 0.5, -0.7);

varying vec3 facing;
varying float rise;

void vertex() {
	float own = float(INSTANCE_ID);
	VERTEX.y += 0.05 * sin(TIME * (0.16 + 0.03 * mod(own, 5.0)) + own * 1.9);
	rise = VERTEX.y;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float lit = step(0.18, dot(facing, light_way));
	vec3 color = mix(shade_color * 1.6, light_color * 0.62, lit * 0.8 + 0.14);
	float far = smoothstep(120.0, 290.0, length(VERTEX));
	color = mix(color, haze_color, clamp(0.34 + 0.40 * far + 0.30 * smoothstep(0.0, -0.8, rise), 0.0, 0.92));
	ALBEDO = color;
}
