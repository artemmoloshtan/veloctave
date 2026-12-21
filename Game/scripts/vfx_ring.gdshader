shader_type spatial;
// Expanding shockwave ring on a quad: a soft band that thins and fades as `progress` goes 0 -> 1.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.4, 0.95, 1.0, 1.0);
uniform float progress = 0.0;

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float radius = 0.55 + progress * 0.4;
	float width = mix(0.22, 0.04, progress);
	float band = exp(-pow((r - radius) / width, 2.0));
	float a = band * (1.0 - progress) * (1.0 - progress);
	ALBEDO = color.rgb * 2.0;
	ALPHA = clamp(a, 0.0, 1.0);
}
