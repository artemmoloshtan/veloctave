shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, shadows_disabled;

// UV.x = metres across the strip, UV.y = metres along it.
uniform float pulse = 1.0;
uniform vec3 color : source_color = vec3(1.0, 0.58, 0.12);
uniform float width = 6.5;
uniform float chevron_len = 7.0;

void fragment() {
	float w = width;
	float cx = abs(UV.x - w * 0.5);
	// Chevrons pointing forward: a distinct shape, readable without colour.
	float chev = fract((UV.y + cx * 0.9) / chevron_len);
	float band = smoothstep(0.0, 0.08, chev) * (1.0 - smoothstep(0.32, 0.4, chev));
	float edge = step(w * 0.5 - 0.35, cx);
	float entry = 1.0 - smoothstep(0.0, 1.2, UV.y);
	float a = clamp(band * 0.55 + edge * 0.8 + entry, 0.0, 1.0);
	ALBEDO = color * a * pulse * 0.6;
	ALPHA = a;
}
