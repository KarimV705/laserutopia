// Warm light coming out of the seams between marble slabs.
// The ribbon's vertex alpha sets the falloff across it; `intensity` scales it.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 glow_color : source_color = vec4(1.0, 0.86, 0.55, 1.0);
uniform float intensity = 1.0;
// How much the light breathes (0 = steady).
uniform float pulse = 0.18;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float wave = 1.0 - pulse + pulse * sin(TIME * 1.4 + (world_pos.x + world_pos.z) * 0.6);
	float a = COLOR.a;
	ALBEDO = glow_color.rgb;
	ALPHA = clamp(a * a * intensity * wave, 0.0, 1.0);
}
