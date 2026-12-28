// The stars in the gateway ring over the way down: a slow whirl of violet and
// white in a few flat tones, with stars that twinkle. The only cold light of
// the Ember Realm, so it is drawn through any haze. `open` goes from 0 to 1
// when the guardian has fallen. Used by GatewayRing.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

#include "res://shaders/flat_noise.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.10, 0.06, 0.30);
uniform vec3 mid_color : source_color = vec3(0.34, 0.25, 0.78);
uniform vec3 pale_color : source_color = vec3(0.74, 0.70, 1.0);
uniform vec3 star_color : source_color = vec3(0.96, 0.95, 1.0);
uniform float open : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float reach = length(at);
	float edge = 0.97 + 0.03 * sin(atan(at.y, at.x) * 9.0 + TIME);
	if (reach > edge) {
		discard;
	}
	float angle = atan(at.y, at.x) + (1.0 - reach) * 3.2 - TIME * (0.10 + 0.25 * open);
	vec2 turned = vec2(cos(angle), sin(angle)) * reach;
	float cloud = flat_noise(turned * 3.4 + 7.0) * 0.6 + flat_noise(turned * 7.5 + 2.0) * 0.4;
	float bright = cloud + 0.45 * (1.0 - reach) * (0.5 + open) + 0.12 * open;
	vec3 color = mix(deep_color, mid_color, step(0.46, bright));
	color = mix(color, pale_color, step(0.74, bright));
	color = mix(color, star_color, step(1.02 - 0.18 * open, bright));
	vec2 sky = turned * 17.0;
	vec2 cell = floor(sky);
	float lucky = flat_hash(cell);
	vec2 spot = vec2(flat_hash(cell + 3.1), flat_hash(cell + 8.7)) * 0.6 + 0.2;
	float size = (0.10 + 0.16 * flat_hash(cell + 1.3)) * (0.6 + 0.4 * sin(TIME * 2.0 + lucky * 40.0));
	vec2 off = abs(fract(sky) - spot);
	// Four-pointed stars.
	float star = step(off.x + off.y + 5.0 * off.x * off.y, size) * step(0.62, lucky);
	color = mix(color, star_color * 1.5, star);
	color = mix(color, pale_color * 1.4, step(edge - 0.035, reach));
	ALBEDO = color * (1.05 + 0.45 * open);
}
