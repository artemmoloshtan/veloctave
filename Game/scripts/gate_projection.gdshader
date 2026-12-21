shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
uniform bool finish = false;
varying vec2 panel;
void vertex() {
	panel = VERTEX.xy;
}
void fragment() {
	// Static, anti-aliased scanlines. The race timer drives the five start lamps separately.
	float line = panel.y * 8.0;
	float contrast = 1.0 - smoothstep(0.15, 0.48, fwidth(line));
	float scan = cos(line * 6.2831853) * contrast;
	float rim = smoothstep(8.9, 11.36, abs(panel.x));
	vec3 hue = finish ? vec3(1.0, 0.26, 0.025) : vec3(0.035, 0.64, 1.0);
	ALBEDO = hue * (0.19 + 0.055 * scan + 0.72 * rim);
	ALPHA = 0.51 + 0.06 * scan + 0.21 * rim;
}
