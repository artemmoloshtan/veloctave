shader_type spatial;
// Opaque cloud sea below the road. Two scales of slowly scrolling noise in world space,
// tinted by the active sky palette (global uniforms). Distance fog and a blend to the
// horizon colour hide the plane's far edge.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
global uniform vec3 cloud_color;
global uniform vec3 cloud_shadow;
global uniform vec3 cloud_far;
global uniform float cloud_time;
uniform float large_scale = 2200.0;
uniform float small_scale = 520.0;
uniform float far_start = 4500.0;
uniform float far_end = 11000.0;
uniform float floor_dim = 1.0;   // darker when it is the floor under the volumetric layer

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float a = texture(noise_tex, p / large_scale + vec2(cloud_time * 0.0035, cloud_time * 0.0012)).r;
	float b = texture(noise_tex, p / small_scale + vec2(-cloud_time * 0.008, cloud_time * 0.005)).r;
	float d = a * 0.62 + b * 0.38;
	float billow = smoothstep(0.28, 0.78, d);
	vec3 col = mix(cloud_shadow, cloud_color, billow);
	// Soft highlight on the tops of the larger billows.
	col += cloud_color * 0.12 * smoothstep(0.6, 0.85, a);
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	col *= floor_dim;
	col = mix(col, cloud_far, smoothstep(far_start, far_end, dist));
	ALBEDO = col;
}
