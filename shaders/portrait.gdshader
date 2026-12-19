// An official on the terminal's screen. The bust gathers out of scattered
// blocks as the picture comes in: `gathered` goes from 0 (dust) to 1 (whole).
// The side the dust drifts from settles last.
shader_type canvas_item;

uniform float gathered : hint_range(0.0, 1.0) = 1.0;
uniform vec4 screen_color : source_color = vec4(0.094, 0.133, 0.42, 1.0);
// Side of a block, in pixels of the picture.
uniform float block = 4.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 pixel = floor(UV * size);
	vec2 cell = floor(pixel / block);
	vec2 at = cell * block / size;
	// When this block settles: lower left first, upper right last.
	float start = clamp(0.35 * at.x + 0.25 * (1.0 - at.y) + 0.4 * hash(cell), 0.0, 1.0) * 0.7;
	float settled = clamp((gathered - start) / 0.3, 0.0, 1.0);
	float away = 1.0 - settled;
	vec2 drift = floor(vec2(-9.0, 7.0) * away * away * (0.4 + hash(cell + 5.0))) * block;
	vec2 source = (pixel + drift + 0.5) / size;
	bool inside = source.x >= 0.0 && source.x < 1.0 && source.y >= 0.0 && source.y < 1.0;
	vec4 picture = inside ? texture(TEXTURE, source) : screen_color;
	COLOR = hash(cell + 11.0) < settled * 1.01 ? picture : screen_color;
}
