// Fog of war laid as a Roman mosaic: hexagonal tesserae with grout between
// them. Each tessera decides on its own when to cover the ground, so the edge
// of the known world crumbles into scattered tiles instead of a soft blur.
// Far from the known lands the tesserae take the pastel colors of a sunset.
// `reveal` holds, per cell, the distance to the nearest known land
// (0..1 of reveal_max world units).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D reveal : filter_linear, repeat_disable;
uniform vec4 reveal_rect;       // x, z, width, depth of the reveal texture, world units
uniform float reveal_max = 8.0;
uniform vec4 map_rect;          // extent of the map data, world units
uniform vec4 fog_color : source_color = vec4(0.93, 0.91, 0.87, 1.0);
uniform vec4 dusk_color : source_color = vec4(0.88, 0.78, 0.9, 1.0);
uniform vec4 grout_color : source_color = vec4(0.62, 0.6, 0.66, 1.0);
uniform float fog_start = 1.0;  // distance from the known lands where the fog begins
uniform float fog_end = 7.5;    // ... and where it is thick
// Light of the time of day on flat ground.
uniform vec4 light : source_color = vec4(0.95, 0.95, 0.95, 1.0);
uniform float tessera = 0.34;   // size of a tile, world units

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * value_noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

// Hex grid: xy = centre of the tile in grid units, z = distance to its edge
// (0 on the edge, 0.5 in the centre).
vec3 hex_tile(vec2 p) {
	const vec2 r = vec2(1.0, 1.7320508);
	vec2 h = r * 0.5;
	vec2 a = mod(p, r) - h;
	vec2 b = mod(p - h, r) - h;
	vec2 gv = dot(a, a) < dot(b, b) ? a : b;
	vec2 q = abs(gv);
	float to_edge = 0.5 - max(dot(q, normalize(r)), q.x);
	return vec3(p - gv, to_edge);
}

// How thick the fog is at a point of the ground, 0..1.
float fog_at(vec2 xz, float clouds) {
	vec2 uv = (xz - reveal_rect.xy) / reveal_rect.zw;
	float d = reveal_max;
	if (uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0) {
		d = texture(reveal, uv).r * reveal_max;
	}
	float fog = smoothstep(fog_start, fog_end, d + (clouds - 0.5) * 2.4);
	vec2 inside = min(xz - map_rect.xy, map_rect.xy + map_rect.zw - xz);
	float edge = min(inside.x, inside.y);
	return max(fog, 1.0 - smoothstep(0.3, 3.0, edge + (clouds - 0.5) * 1.5));
}

void fragment() {
	vec3 tile = hex_tile(world_pos.xz / tessera);
	vec2 centre = tile.xy * tessera;
	vec2 drift = vec2(TIME * 0.02, TIME * 0.012);
	float clouds = fbm(centre * 0.45 + drift);
	float fog = fog_at(centre, clouds);

	// A tile is laid once the fog passes its own threshold.
	float threshold = hash(tile.xy) * 0.4 + 0.3;
	float laid = smoothstep(threshold - 0.05, threshold + 0.05, fog);

	// Tesserae differ a little in tone, like cut stone.
	float tone = 0.94 + 0.09 * hash(tile.xy + 17.0);
	float dusk = smoothstep(0.55, 1.0, fog) * (0.55 + 0.45 * fbm(centre * 0.12));
	vec3 color = mix(fog_color.rgb, dusk_color.rgb, dusk) * tone;
	float grout = smoothstep(0.015, 0.06, tile.z);
	color = mix(grout_color.rgb, color, mix(0.35, 1.0, grout));

	ALBEDO = color * min(light.rgb * 1.08, vec3(1.0));
	ALPHA = laid * mix(0.5, 0.97, fog);
}
