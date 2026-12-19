// The map as the terminal shows it: the sun is low in the west, dusk gathers
// in the east and the corners of the tube are dark. Multiplies the picture
// under it, so the lapis names keep their contrast.
shader_type canvas_item;
render_mode blend_mul, unshaded;

uniform vec4 west : source_color = vec4(1.0, 0.96, 0.9, 1.0);
uniform vec4 east : source_color = vec4(0.84, 0.79, 0.97, 1.0);
uniform float corners : hint_range(0.0, 1.0) = 0.26;
// Lines of the raster, barely there.
uniform float raster : hint_range(0.0, 0.2) = 0.035;

void fragment() {
	float t = smoothstep(0.1, 1.0, UV.x * 0.85 + UV.y * 0.2);
	vec3 light = mix(west.rgb, east.rgb, t);
	vec2 q = (UV - 0.5) * vec2(1.0, 0.9);
	light *= 1.0 - corners * smoothstep(0.3, 0.75, length(q));
	light *= 1.0 - raster * step(2.0, mod(FRAGCOORD.y, 4.0));
	COLOR = vec4(light, 1.0);
}
