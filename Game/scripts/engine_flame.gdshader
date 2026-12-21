shader_type spatial;
// Exhaust jet behind one nozzle, drawn on a quad that turns around the thrust axis (+Z) to
// face the camera. White-hot at the nozzle, orange further out, with shock diamonds on boost.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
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

// How nearly the camera looks down the jet's axis (1 = straight down it). A flat ribbon seen
// end-on collapses into a bright line across the nozzle, so it fades out there and the
// stacked plume (engine_plume.gdshader) takes over.
varying float edge_on;

void vertex() {
	// Quad comes in as x in [-1, 1], y in [-0.5, 0.5]; UV.y runs 0 at the nozzle to 1 at the tip.
	float along = UV.y * len;
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 axis = vec3(0.0, 0.0, 1.0);
	vec3 p = axis * along;
	vec3 side = normalize(cross(axis, normalize(cam - p) + vec3(0.0, 1e-4, 0.0)));
	VERTEX = p + side * VERTEX.x * radius * 1.6;
	edge_on = abs(normalize(cam).z);
}

void fragment() {
	float u = UV.y;
	float v = abs(UV.x * 2.0 - 1.0) * 1.6;   // 1.0 = nozzle radius
	float n = texture(noise_tex, vec2(u * 1.5 - TIME * 6.0 + seed, UV.x * 0.6 + seed)).r;
	// Jet profile: full width at the nozzle, pinching to a point, wobbling with the noise.
	float r = mix(0.8, 0.05, pow(u, 0.8)) * (0.85 + 0.3 * n);
	float body = smoothstep(r, r * 0.3, v);
	float core = smoothstep(r * 0.45, 0.0, v) * (1.0 - u);
	float diamonds = 1.0 + boost * 0.9 * pow(abs(sin(u * 15.0 - 1.2)), 8.0) * (1.0 - u);
	// At cruise the jet starts a little behind the exit and stays translucent, so the glowing
	// rings and dark centre of the nozzle read through it; on boost it fills in white-hot.
	float start = mix(0.14, 0.0, boost);
	float fadeout = smoothstep(1.0, 0.55, u) * smoothstep(start * 0.5, start + 0.06, u);
	vec3 c = mix(hot.rgb, mid.rgb, smoothstep(0.0, 0.3 - boost * 0.08, u + v * 0.5 + (1.0 - boost) * 0.15));
	float b = (body * 0.45 + core * (0.35 + 1.1 * boost)) * diamonds * fadeout * (0.4 + 0.6 * throttle + boost * 0.25);
	b *= 1.0 - smoothstep(0.72, 0.93, edge_on);
	ALBEDO = c * b * energy * soft_fade(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX);
	ALPHA = 1.0;
}
