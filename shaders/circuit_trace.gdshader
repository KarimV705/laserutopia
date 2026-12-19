// Roads of the empire, laid like the traces of a circuit board. At night
// signals run along them. UV.x is the way along the road in map pixels.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec4 copper : source_color = vec4(0.8, 0.58, 0.44, 1.0);
uniform vec4 signal : source_color = vec4(1.0, 0.8, 0.45, 1.0);
// Light of the time of day on flat ground, and how far the lamps are lit.
uniform vec4 light : source_color = vec4(0.95, 0.95, 0.95, 1.0);
uniform float lamps = 0.0;
// Length of a dash and its gap; 0 for a solid line.
uniform float dash = 0.0;

void fragment() {
	if (dash > 0.0 && fract(UV.x / dash) > 0.6) {
		discard;
	}
	// One signal every 420 pixels, with a short tail.
	float tail = fract(UV.x / 420.0 - TIME * 0.22);
	float glow = smoothstep(0.8, 1.0, tail) * lamps;
	ALBEDO = mix(copper.rgb * light.rgb, signal.rgb, clamp(glow + lamps * 0.3, 0.0, 1.0));
}
