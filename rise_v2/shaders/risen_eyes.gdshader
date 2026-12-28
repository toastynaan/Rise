// The fire in the eye sockets of the Risen.
//
// COLOR.r of the model is how hot a face burns: the socket walls are low, the
// ember is high. `power` runs from 0 (a fresh run) to 1 (Mythic) and `flare`
// is added for a moment by casts and level-ups. See RisenLook.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform float power : hint_range(0.0, 1.0) = 0.0;
uniform float flare = 0.0;
// 1 is lit, 0 is out: blinks and death.
uniform float lit : hint_range(0.0, 1.0) = 1.0;
uniform vec3 deep_color : source_color = vec3(0.32, 0.015, 0.0);
uniform vec3 fire_color : source_color = vec3(1.0, 0.30, 0.02);
uniform vec3 core_color : source_color = vec3(1.0, 0.80, 0.30);

void fragment() {
	float quick = sin(TIME * 23.0) * 0.5 + sin(TIME * 37.0 + 1.3) * 0.3 + sin(TIME * 11.0 + 4.0) * 0.4;
	float heat = COLOR.r * (1.0 + quick * 0.05);
	// More power fills the whole socket with light.
	heat = pow(heat, mix(1.0, 0.62, clamp(power + flare * 0.4, 0.0, 1.0)));
	vec3 color = mix(vec3(0.01, 0.0, 0.0), deep_color, smoothstep(0.0, 0.25, heat));
	color = mix(color, fire_color, smoothstep(0.18, 0.62, heat));
	color = mix(color, core_color, smoothstep(0.72, 1.0, heat));
	float strength = (1.6 + power * 2.6 + flare * 3.0) * mix(0.35, 1.0, smoothstep(0.1, 0.7, heat));
	ALBEDO = color * strength * lit + vec3(0.012, 0.006, 0.008) * (1.0 - lit);
}
