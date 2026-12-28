shader_type canvas_item;
render_mode unshaded;
// A window that has hung: torn rows, blocks out of place, colours apart, and
// the trail of copies a frozen Windows 95 window leaves behind. Drawn over the
// window by WindowGlitch, which rolls a new seed about twelve times a second.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 area = vec2(100.0);      // size of this overlay
uniform vec2 room = vec2(1000.0);     // size of the viewport, same units
uniform vec4 window = vec4(0.0);      // position and size of the window in the overlay
uniform float strength = 0.0;
uniform float seed = 0.0;
uniform vec4 ink : source_color;
uniform vec4 rose : source_color;
uniform vec4 azure : source_color;

const vec2 TRAIL = vec2(12.0, 9.0);

float roll(vec2 p) {
	return fract(sin(dot(p + seed, vec2(12.9898, 78.233))) * 43758.5453);
}

bool within(vec2 p) {
	return all(greaterThanEqual(p, window.xy)) && all(lessThan(p, window.xy + window.zw));
}

// Rows that slide out on one side come back on the other.
vec2 wrap(vec2 p) {
	return window.xy + mod(p - window.xy, window.zw);
}

void fragment() {
	vec2 p = floor(UV * area);
	vec2 q = p;
	bool hit = within(p);
	for (int k = 1; k <= 5; k++) {
		if (!hit && float(k) <= strength * 5.0 && within(p - TRAIL * float(k))) {
			q = p - TRAIL * float(k);
			hit = true;
		}
	}
	if (!hit) {
		discard;
	}
	vec2 from = q;
	float row = floor(q.y / 14.0);
	float slab = floor(q.y / 46.0);
	if (roll(vec2(row, 1.0)) < strength * 0.3) {
		from.x += floor((roll(vec2(row, 2.0)) - 0.5) * 140.0 * strength);
	}
	if (roll(vec2(slab, 3.0)) < strength * 0.35) {
		from.x += floor((roll(vec2(slab, 4.0)) - 0.5) * 70.0 * strength);
	}
	vec2 cell = floor(q / vec2(56.0, 22.0));
	if (roll(cell) < strength * 0.1) {
		from += floor((vec2(roll(cell + 7.0), roll(cell + 13.0)) - 0.5) * 220.0 * strength);
	}
	float split = floor(strength * 6.0 * roll(vec2(slab, 5.0)) + 0.5);
	vec2 unit = 1.0 / room;
	vec3 c;
	c.r = texture(screen, SCREEN_UV + (wrap(from + vec2(split, 0.0)) - p) * unit).r;
	c.g = texture(screen, SCREEN_UV + (wrap(from) - p) * unit).g;
	c.b = texture(screen, SCREEN_UV + (wrap(from - vec2(split, 0.0)) - p) * unit).b;
	// Runs of junk from the video memory, in character cells.
	vec2 junk = floor(q / vec2(64.0, 16.0));
	if (roll(junk + 31.0) < strength * 0.06) {
		vec3 paint = roll(junk + 3.0) < 0.4 ? ink.rgb : (roll(junk + 4.0) < 0.5 ? rose.rgb : azure.rgb);
		c = mix(c, paint, step(0.5, roll(floor(q / 2.0))));
	}
	COLOR = vec4(c, 1.0);
}
