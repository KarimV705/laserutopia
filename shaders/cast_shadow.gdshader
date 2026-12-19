// The shadow of a body on the plane it stands on: every point slides down
// along the sunbeam. Drawn in the color the plane has without the sun, opaque,
// so overlapping parts of one shadow do not add up.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, skip_vertex_transform;

// Color of the plane, and the light left on it in the shadow.
uniform vec4 surface : source_color = vec4(1.0);
uniform vec4 light : source_color = vec4(0.66, 0.66, 0.66, 1.0);
// Where a point one unit up throws its shadow, world units along x and z.
uniform vec2 reach = vec2(1.0, 0.5);
// Height over the plane.
uniform float lift = 0.004;

void vertex() {
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
	float plane = MODEL_MATRIX[3].y;
	world.xz += reach * max(world.y - plane, 0.0);
	world.y = plane + lift;
	VERTEX = (VIEW_MATRIX * world).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	ALBEDO = surface.rgb * light.rgb;
}
