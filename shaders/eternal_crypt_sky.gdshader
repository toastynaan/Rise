// The vault over the Eternal Crypt. It is a ceiling, not a sky: great ribs
// cross high above, and here and there a crack lets pale light in. It moves
// against the city below as a real ceiling would. Towers of tombs stand along
// the horizon. Used by WorldWeather, with the same colours as world_sky.
shader_type sky;

uniform vec3 high_color : source_color = vec3(0.05, 0.08, 0.16);
uniform vec3 mist_color : source_color = vec3(0.20, 0.42, 0.50);
uniform vec3 far_color : source_color = vec3(0.18, 0.20, 0.34);
uniform vec3 warm_color : source_color = vec3(1.0, 0.62, 0.32);
uniform vec3 ridge_color : source_color = vec3(0.08, 0.10, 0.16);
uniform float ridge_height = 0.3;
uniform float ridge_sharpness = 0.4;
uniform vec3 cloud_color : source_color = vec3(0.4, 0.4, 0.55);
// How many cracks let light in.
uniform float clouds = 0.3;
uniform float stars = 0.0;
uniform vec3 sun_color : source_color = vec3(1.0);
uniform vec3 sun_way = vec3(-0.5, 0.5, 0.6);
uniform vec3 way_down = vec3(0.0, 0.0, -112.0);
uniform vec3 doom_color : source_color = vec3(0.36, 0.04, 0.05);
uniform float doom = 0.0;

const float CEILING = 112.0;
const float BAY = 62.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// How far the borders between the cells of a rough net are away.
float net(vec2 p) {
	vec2 cell = floor(p);
	float first = 8.0;
	float second = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 other = cell + vec2(float(x), float(y));
			float gap = length(other + vec2(hash(other), hash(other + 31.7)) - p);
			if (gap < first) {
				second = first;
				first = gap;
			} else if (gap < second) {
				second = gap;
			}
		}
	}
	return second - first;
}

// The top edge of a row of tombs and spires. `around` goes once around.
float ridge(float around, float count, float own) {
	float spot = around * count;
	float mine = mod(floor(spot), count);
	float across = abs(fract(spot) - 0.5);
	float tall = 0.30 + 0.70 * hash(vec2(mine, own));
	float width = 0.24 + 0.22 * hash(vec2(mine, own + 6.0));
	float body = tall * step(across, width);
	// Half of them carry a pointed roof.
	float roof = (tall + max(width - across, 0.0) * 1.7) * step(across, width) * step(0.45, hash(vec2(mine, own + 11.0)));
	return max(0.22, max(body, roof)) * mix(0.8, 1.0, ridge_sharpness);
}

void sky() {
	vec3 way = normalize(EYEDIR);
	vec2 flat_way = normalize(way.xz + vec2(0.0001));
	float toward = dot(flat_way, normalize(way_down.xz - POSITION.xz + vec2(0.0001)));
	float height = max(way.y, 0.0);
	vec3 haze = mix(far_color, mist_color, smoothstep(-0.9, 0.35, toward));
	float warmth = smoothstep(0.95, 1.0, toward) * (1.0 - smoothstep(0.0, 0.34, height));
	vec3 color = mix(mix(haze, warm_color, warmth * 0.16), high_color, smoothstep(0.0, 0.50, height));
	if (!AT_CUBEMAP_PASS) {
		float up = max(way.y, 0.015);
		vec2 at = POSITION.xz + way.xz / up * (CEILING - POSITION.y);
		float away = length(at - POSITION.xz);
		float clear = exp(-away / 190.0);
		// The bays of the vault: ribs along both ways, and crosswise.
		vec2 bay = at / BAY;
		vec2 edge = abs(fract(bay) - 0.5);
		vec2 inside = fract(bay) - 0.5;
		float rib = max(step(0.452, max(edge.x, edge.y)), max(step(abs(inside.x - inside.y), 0.034), step(abs(inside.x + inside.y), 0.034)));
		float bulge = max(edge.x, edge.y);
		vec3 web = mix(high_color * 0.65, high_color * 1.35, step(0.30, bulge) * 0.5 + step(0.18, bulge) * 0.5);
		vec3 ceiling = mix(web, cloud_color * 0.55, rib);
		color = mix(color, ceiling, clear);
		// Cracks with light behind them.
		float rough = net(at * 0.030 + (noise(at * 0.11) - 0.5) * 0.30);
		float where = smoothstep(1.0 - clouds, 1.16 - clouds, noise(at * 0.011 + 17.0));
		float wide = 0.075 * where;
		float crack = (1.0 - smoothstep(wide * 0.85, wide * 0.85 + 0.006, rough)) * step(0.05, where);
		float halo = (1.0 - smoothstep(0.0, 0.45, rough)) * where;
		color += sun_color * (crack * 0.42 + halo * 0.15) * exp(-away / 150.0);
		float around = atan(way.z, way.x) / 6.28318 + 0.5;
		vec3 behind = mix(haze, warm_color, warmth * 0.22);
		if (ridge_height > 0.0) {
			color = mix(color, mix(behind, ridge_color, 0.30), step(way.y, ridge(around, 64.0, 1.0) * ridge_height * 0.60));
			color = mix(color, mix(behind, ridge_color, 0.62), step(way.y, ridge(around + 0.31, 41.0, 2.0) * ridge_height * 0.38));
		}
	}
	float light = dot(color, vec3(0.3, 0.55, 0.15));
	COLOR = mix(color, doom_color * (0.35 + light * 1.4), doom);
}
