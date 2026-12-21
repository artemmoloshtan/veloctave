shader_type spatial;
// R03-B field sheet: a soft translucent membrane with four thin filaments, brightest at the
// root and fading to the top, plus a cyan-white spot at an impact.
// COLOR: edge tint, alpha = length fade. UV: (track s, height 0..1). UV2: (glow, spot).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float energy = 2.2;

varying vec4 vcol;
varying vec2 vuv2;

void vertex() {
	vcol = COLOR;
	vuv2 = UV2;
}

float band(float y, float c, float w) {
	float fw = fwidth(y) + 1e-4;
	// Thinner than a pixel far away: keep the filament's light, spread over the pixel, so the
	// four lines do not break into crawling dashes along the barrier.
	return (1.0 - smoothstep(w - fw, w + fw, abs(y - c))) * clamp(w / fw, 0.0, 1.0);
}

void fragment() {
	float q = UV.y;
	float glow = vuv2.x;
	float spot = vuv2.y;
	// Membrane: fades upward, with a slow shimmer running along the edge.
	float shimmer = 0.85 + 0.15 * sin(UV.x * 2.3 - TIME * 9.0) * sin(UV.x * 0.7 + TIME * 3.0);
	float membrane = (1.0 - q) * 0.22 + 0.06;
	float fil = 0.0;
	for (int i = 1; i <= 4; i++) {
		fil += band(q, float(i) * 0.22, 0.012) * (1.15 - float(i) * 0.18);
	}
	float root = band(q, 0.015, 0.03);
	float top_fade = smoothstep(1.0, 0.82, q);
	float b = (membrane * shimmer + fil * 0.55 + root * 0.8) * glow * top_fade;
	vec3 c = vcol.rgb * b;
	// Impact spot: cyan-white, strongest low on the sheet beside the hull.
	c += mix(vcol.rgb, vec3(1.0), 0.6) * spot * (1.0 - q * 0.6) * 1.6;
	ALBEDO = c * vcol.a * energy;
	ALPHA = 1.0;
}
