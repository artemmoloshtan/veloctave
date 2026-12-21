shader_type spatial;
// See-through ghost shell: body colour in the middle, a coloured glow on the edges.
render_mode blend_mix, cull_back, depth_draw_opaque, specular_disabled;

uniform vec4 tint : source_color = vec4(0.35, 0.6, 1.0, 1.0);
uniform vec4 body : source_color = vec4(0.05, 0.1, 0.3, 1.0);
uniform float alpha = 0.38;
uniform float fade = 1.0;      // 0 = invisible (overlapping the player)

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = mix(body.rgb, tint.rgb, rim * 0.55);
	EMISSION = tint.rgb * (0.25 + rim * 1.8);
	ALPHA = clamp(alpha + rim * 0.5, 0.0, 0.95) * fade;
	ROUGHNESS = 0.4;
}
