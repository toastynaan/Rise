// The sky of the Ember Realm: dark red-violet above, burning haze below, heaps
// of ash lit from beneath, jagged black ridges, and a volcano with lava on its
// flanks. The haze over the way down turns violet, because the stars of the
// gateway are cold. Takes the parameters of world_sky.gdshader.
shader_type sky;

uniform vec3 high_color : source_color = vec3(0.10, 0.04, 0.12);
uniform vec3 mist_color : source_color = vec3(0.62, 0.20, 0.12);
uniform vec3 far_color : source_color = vec3(0.32, 0.10, 0.14);
uniform vec3 warm_color : source_color = vec3(1.0, 0.45, 0.16);
uniform vec3 ridge_color : source_color = vec3(0.09, 0.04, 0.09);
uniform float ridge_height = 0.2;
uniform float ridge_sharpness = 0.5;
uniform vec3 cloud_color : source_color = vec3(0.30, 0.11, 0.17);
uniform float clouds = 0.5;
uniform float stars = 0.0;
uniform vec3 sun_color : source_color = vec3(1.0);
uniform vec3 sun_way = vec3(-0.5, 0.5, 0.6);
uniform vec3 way_down = vec3(0.0, 0.0, -112.0);
uniform vec3 doom_color : source_color = vec3(0.50, 0.05, 0.04);
uniform float doom = 0.0;
// Where the volcano stands, seen from anywhere: x and z.
uniform vec2 volcano_way = vec2(-0.56, -0.83);
uniform float volcano_height = 0.27;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(hash(cell), hash(cell + vec3(1.0, 0.0, 0.0)), f.x), mix(hash(cell + vec3(0.0, 1.0, 0.0)), hash(cell + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float high = mix(mix(hash(cell + vec3(0.0, 0.0, 1.0)), hash(cell + vec3(1.0, 0.0, 1.0)), f.x), mix(hash(cell + vec3(0.0, 1.0, 1.0)), hash(cell + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(low, high, f.z);
}

// Sharp peaks. `around` goes once around from 0 to 1.
float ridge(float around, float count, float own) {
	float spot = around * count;
	float mine = floor(spot);
	float across = fract(spot);
	float here = hash(vec3(mod(mine, count), own, 3.0));
	float next = hash(vec3(mod(mine + 1.0, count), own, 3.0));
	float peak = hash(vec3(mod(mine, count), own, 7.0));
	float slope = mix(mix(here, peak + 0.3, across * 2.0), mix(peak + 0.3, next, across * 2.0 - 1.0), step(0.5, across));
	return mix(mix(here, next, across), slope, ridge_sharpness);
}

// The volcano. `side` is how far to its side, in radians.
vec3 add_volcano(vec3 color, float side, float height, vec3 haze) {
	float share = clamp(1.0 - abs(side) / 0.66, 0.0, 1.0);
	float jag = 0.010 * sin(side * 47.0) + 0.006 * sin(side * 113.0 + 2.0);
	float edge = volcano_height * pow(share, 1.7) * 1.32 + jag * share;
	edge = min(edge, volcano_height * (0.93 + 0.04 * sin(side * 60.0)) + 0.10 * abs(side));
	// Ash that climbs out of it in heaps and leans away with the wind.
	float over = height - volcano_height * 0.86;
	float lean = side - over * over * 1.9 - over * 0.22;
	vec3 at = vec3(lean * 8.0, height * 9.0 - TIME * 0.035, 4.0 + TIME * 0.01);
	float lump = noise(at) * 0.55 + noise(at * 2.3 + 5.0) * 0.30 + noise(at * 5.0) * 0.15;
	float plume = 0.055 + max(over, 0.0) * 0.55;
	float inside = 1.0 - abs(lean) / plume + (lump - 0.5) * 1.5;
	float shows = step(0.18, inside) * step(0.0, over) * (1.0 - smoothstep(0.26, 0.50, over));
	vec3 ash = mix(ridge_color * 1.5, ridge_color * 2.4 + haze * 0.10, step(0.52, lump));
	// Its bellies are lit by the crater.
	ash = mix(ash, warm_color * 0.62, step(0.50 + over * 2.2, lump));
	color += warm_color * 0.42 * exp(-13.0 * length(vec2(side * 0.7, max(over, 0.0)))) * step(edge, height);
	color = mix(color, ash, shows);
	if (height < edge) {
		vec3 rock = mix(haze, ridge_color, clamp(0.50 + height * 2.0, 0.0, 0.92));
		rock = mix(rock, rock * 1.35 + vec3(0.02, 0.005, 0.015), step(0.0, side + 0.03 * sin(height * 50.0) + 0.01 * sin(height * 130.0)));
		float drop = clamp((volcano_height * 0.93 - height) / volcano_height, 0.0, 1.0);
		float lava = 0.0;
		for (int n = 0; n < 4; n++) {
			float own = float(n);
			float line = (own - 1.6) * (0.010 + 0.115 * drop) + 0.009 * sin(drop * 9.0 + own * 2.4) + 0.004 * sin(drop * 27.0 + own);
			float thick = 0.0016 + 0.0042 * drop * (1.0 - drop) * 2.0 + 0.0018 * (1.0 - drop);
			lava = max(lava, step(abs(side - line), thick) * step(drop, 0.86 - 0.19 * mod(own * 1.7, 2.0)));
		}
		color = mix(rock, warm_color * 1.25, lava);
	}
	return color;
}

void sky() {
	vec3 way = normalize(EYEDIR);
	vec2 flat_way = normalize(way.xz + vec2(0.0001));
	vec2 to_exit = normalize(way_down.xz - POSITION.xz + vec2(0.0001));
	float toward = dot(flat_way, to_exit);
	float height = max(way.y, 0.0);
	vec2 volcano = normalize(volcano_way);
	float side = atan(flat_way.x * -volcano.y + flat_way.y * volcano.x, dot(flat_way, volcano));
	vec3 haze = mix(far_color, mist_color, smoothstep(2.6, 0.5, abs(side)));
	vec3 low = mix(haze, warm_color, 0.45 * smoothstep(0.9, 0.0, abs(side)) * (1.0 - smoothstep(0.0, 0.16, height)));
	vec3 color = mix(low, haze * 0.8, smoothstep(0.0, 0.14, height));
	color = mix(color, high_color, smoothstep(0.06, 0.55, height));
	// The stars of the gateway cool the haze behind it.
	color = mix(color, vec3(0.30, 0.17, 0.42), 0.55 * smoothstep(0.90, 1.0, toward) * (1.0 - smoothstep(0.05, 0.34, height)));
	if (!AT_CUBEMAP_PASS) {
		if (stars > 0.0) {
			vec3 cell = floor(way * 90.0);
			float lucky = hash(cell);
			color += vec3(0.9, 0.85, 1.0) * step(1.0 - 0.05 * stars, lucky) * smoothstep(0.34, 0.10, length(fract(way * 90.0) - 0.5)) * smoothstep(0.25, 0.6, height);
		}
		if (clouds > 0.0) {
			vec3 at = way * vec3(2.2, 6.4, 2.2) + vec3(TIME * 0.010, 0.0, TIME * 0.005);
			float heap = noise(at) * 0.6 + noise(at * 2.3 + 5.0) * 0.28 + noise(at * 5.1) * 0.12;
			float edge = 0.78 - clouds * 0.42;
			// Dark heaps with bellies lit from below, in two flat tones.
			vec3 body = mix(cloud_color, cloud_color * 0.62, smoothstep(edge + 0.075, edge + 0.09, heap));
			body = mix(body, mix(cloud_color, warm_color, 0.45), (1.0 - smoothstep(0.10, 0.34, height)) * step(heap, edge + 0.05));
			color = mix(color, body, smoothstep(edge, edge + 0.012, heap) * smoothstep(0.05, 0.20, height));
		}
		color = add_volcano(color, side, height, haze);
		float around = atan(way.z, way.x) / 6.28318 + 0.5;
		if (ridge_height > 0.0) {
			color = mix(color, mix(haze, ridge_color, 0.42), step(way.y, ridge(around, 38.0, 1.0) * ridge_height * 0.46));
			color = mix(color, mix(haze, ridge_color, 0.80), step(way.y, ridge(around + 0.31, 23.0, 2.0) * ridge_height * 0.26));
		}
	}
	float light = dot(color, vec3(0.3, 0.55, 0.15));
	COLOR = mix(color, doom_color * (0.35 + light * 2.2), doom * 0.85);
}
