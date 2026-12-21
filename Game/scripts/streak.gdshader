shader_type spatial;
// Velocity-stretched particle (sparks): the quad's long side follows the particle's direction
// of travel (particle_flag_align_y puts it on the particle's Y axis) and turns around that
// axis to face the camera. Colour comes from the particle's colour ramp.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform sampler2D tex : source_color, filter_linear;
uniform float boost = 1.0;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 axis = MODEL_MATRIX[1].xyz;
	float len = length(axis);
	axis /= max(len, 1e-4);
	float wscale = length(MODEL_MATRIX[0].xyz);
	vec3 side = normalize(cross(axis, CAMERA_POSITION_WORLD - centre) + vec3(1e-5));
	vec3 world = centre + axis * VERTEX.y * len + side * VERTEX.x * wscale;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = COLOR.rgb * t.rgb * boost;
	ALPHA = t.a * COLOR.a;
}
