shader_type spatial;
// Sparse translucent cloud wisps, used only where the road dips closest to the cloud sea.
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
global uniform vec3 cloud_color;
global uniform float cloud_time;
uniform float opacity = 0.55;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = texture(noise_tex, wpos.xz / 260.0 + vec2(cloud_time * 0.01, -cloud_time * 0.004)).r;
	vec2 c = UV * 2.0 - 1.0;
	float radial = 1.0 - smoothstep(0.35, 1.0, length(c));
	ALBEDO = cloud_color;
	ALPHA = clamp(smoothstep(0.42, 0.8, n) * radial * opacity, 0.0, 1.0);
}
