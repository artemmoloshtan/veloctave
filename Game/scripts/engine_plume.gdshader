shader_type spatial;
// Exhaust plume seen from behind: a stack of soft camera-facing discs along the thrust axis
// (+Z), large and hot at the nozzle, smaller and redder towards the tip. From behind they
// read as a glowing cone; from the side they hand over to the flat jet (engine_flame).
// Each quad's index along the stack comes in UV2.x (0 .. 1).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
#include "res://scripts/soft_fade.gdshaderinc"

uniform float len = 2.5;
uniform float radius = 0.34;
uniform float throttle = 1.0;
uniform float boost = 0.0;
uniform vec4 hot : source_color = vec4(1.0, 0.93, 0.78, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.45, 0.1, 1.0);
uniform float energy = 1.25;
uniform float seed = 0.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying float t;
varying float vis;

void vertex() {
	t = UV2.x;
	float start = mix(0.14, 0.02, boost) * len;
	vec3 centre = vec3(0.0, 0.0, start + t * len * 0.75);
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	float edge_on = abs(normalize(cam).z);
	vis = smoothstep(0.55, 0.9, edge_on);
	float size = radius * mix(1.25, 0.45, t) * (1.0 + 0.3 * boost);
	vec3 c = (MODELVIEW_MATRIX * vec4(centre, 1.0)).xyz;
	VERTEX = c + vec3(VERTEX.xy * size * 2.0, 0.0);
}

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r = length(d);
	float n = texture(noise_tex, vec2(t * 2.0 - TIME * 5.0 + seed, r + seed)).r;
	float disc = smoothstep(1.0, 0.0, r) * (0.8 + 0.4 * n);
	disc *= disc;
	vec3 c = mix(hot.rgb, mid.rgb, clamp(t * 1.4 + r * 0.4 - boost * 0.3, 0.0, 1.0));
	float b = disc * pow(1.0 - t, 1.4) * (0.18 + 0.3 * throttle + 0.45 * boost) * vis;
	ALBEDO = c * b * energy * soft_fade(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX);
	ALPHA = 1.0;
}
