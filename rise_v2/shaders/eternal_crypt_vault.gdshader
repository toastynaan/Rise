// The vault door over the way down: dark bronze with great cracks, and the
// fire of the next world behind them. The cracks are brighter from far away,
// so that they show through the haze. Used by VaultGate.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/forest_light.gdshaderinc"

uniform vec3 door_color : source_color = vec3(0.30, 0.25, 0.20);
uniform vec3 dark_color : source_color = vec3(0.10, 0.085, 0.09);
uniform vec3 fire_color : source_color = vec3(1.0, 0.42, 0.13);
uniform vec3 hot_color : source_color = vec3(1.0, 0.86, 0.45);
// The middle of the damage and how far it reaches, in meters.
uniform vec3 heart = vec3(0.0, 16.0, 0.0);
uniform float reach = 26.0;

varying vec3 own;
varying vec3 facing;

void vertex() {
	own = VERTEX;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec2 get_cell(vec2 p) {
	vec2 cell = floor(p);
	float first = 8.0;
	float second = 8.0;
	vec2 mine = cell;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 other = cell + vec2(float(x), float(y));
			float gap = length(other + vec2(flat_hash(other), flat_hash(other + 31.7)) - p);
			if (gap < first) {
				second = first;
				first = gap;
				mine = other;
			} else if (gap < second) {
				second = gap;
			}
		}
	}
	return vec2(second - first, flat_hash(mine + 9.0));
}

void fragment() {
	float tone = clamp(facing.y * 0.45 + 0.5, 0.0, 1.0);
	vec3 color = mix(dark_color, door_color, tone);
	vec2 at = own.xy;
	float hurt = 1.0 - smoothstep(reach * 0.25, reach, length((at - heart.xy) * vec2(1.25, 1.0)));
	vec2 big = get_cell(at * 0.088 + (flat_noise(at * 0.35) - 0.5) * 0.35);
	vec2 small = get_cell(at * 0.33 + 7.0 + (flat_noise(at * 0.8) - 0.5) * 0.3);
	float wide = hurt * 0.20 * (0.5 + flat_noise(at * 0.12 + 3.0));
	float crack = 1.0 - flat_step(wide, big.x);
	// Small cracks only run from the great ones, and a few pieces are gone.
	crack = max(crack, (1.0 - flat_step(0.055, small.x)) * step(big.x, 0.30) * step(0.35, hurt));
	crack = max(crack, step(0.80, big.y) * step(0.72, hurt));
	float hot = (1.0 - flat_step(wide * 0.45, big.x)) * step(0.2, hurt);
	float away = length(VERTEX);
	float power = mix(1.15, 13.0, smoothstep(45.0, 190.0, away)) * (0.88 + 0.12 * sin(TIME * 1.7 + at.y * 0.2));
	// The stones next to a crack are lit by it.
	float near_fire = (1.0 - smoothstep(0.0, 0.42, big.x)) * hurt;
	hot = max(hot, step(0.80, big.y) * step(0.72, hurt) * step(0.28, big.x));
	ALBEDO = mix(color, fire_color, crack);
	EMISSION = mix(fire_color, hot_color, hot) * crack * power + fire_color * near_fire * (1.0 - crack) * 0.30 + color * 0.05;
	ROUGHNESS = 1.0;
	sun_share = 1.0;
	light_wobble = 0.5;
}
