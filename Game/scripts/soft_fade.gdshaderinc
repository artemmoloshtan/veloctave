// Soft fade for additive effects: fades a fragment out as it nears opaque geometry behind it
// (the road under the engines), so a glow never ends on a hard intersection line.
uniform sampler2D soft_depth_tex : hint_depth_texture, filter_nearest;
uniform float soft_dist = 0.25;

float soft_fade(vec2 screen_uv, vec3 view_vertex, mat4 inv_proj) {
	float depth = texture(soft_depth_tex, screen_uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 ndc = vec4(screen_uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
#else
	vec4 ndc = vec4(screen_uv * 2.0 - 1.0, depth, 1.0);
#endif
	vec4 vp = inv_proj * ndc;
	float scene_z = -vp.z / vp.w;
	return clamp((scene_z - (-view_vertex.z)) / soft_dist, 0.0, 1.0);
}
