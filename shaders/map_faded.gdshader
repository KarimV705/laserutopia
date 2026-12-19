shader_type canvas_item;
// Fades the source map into a pale, almost colorless engraving so the marble regions read on top of it.

uniform float desaturate : hint_range(0.0, 1.0) = 0.9;
uniform float lighten : hint_range(0.0, 1.0) = 0.62;
uniform vec4 paper : source_color = vec4(0.91, 0.89, 0.84, 1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float l = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(tex.rgb, vec3(l), desaturate);
	col = mix(col, paper.rgb, lighten);
	COLOR = vec4(col, tex.a);
}
