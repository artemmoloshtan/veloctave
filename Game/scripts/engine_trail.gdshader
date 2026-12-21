shader_type spatial;
// Engine trail ribbon. COLOR.r = age along the trail (0 at the nozzle, 1 at the tail),
// COLOR.g = strength, COLOR.b = boost. UV.x = distance the craft had travelled when that
// point was left behind (so the turbulence stays put in the world), UV.y = across.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://scripts/soft_fade.gdshaderinc"

uniform vec4 hot : source_color = vec4(1.0, 0.78, 0.5, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.26, 0.05, 1.0);
uniform vec4 cool : source_color = vec4(0.45, 0.03, 0.02, 1.0);
uniform float energy = 1.0;
uniform float holo = 0.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

void fragment() {
	float u = COLOR.r;
	float amt = COLOR.g;
	float boost = COLOR.b;
	float v = UV.y * 2.0 - 1.0;
	// Two layers: a narrow hot core that dies off quickly, and a wide soft glow that lasts.
	// The core starts as wide as the nozzle (it is the jet) and narrows and cools quickly;
	// boost keeps it hot for longer.
	float core = exp(-v * v * mix(6.0, 40.0, u)) * pow(1.0 - u, mix(9.0, 4.5, boost));
	float glow = exp(-v * v * 3.0) * pow(1.0 - u, 1.25);
	// Turbulence: streaks along the trail plus slower blotches, both pinned to the world.
	float n1 = texture(noise_tex, vec2(UV.x * 0.05, UV.y * 0.35 + 0.2)).r;
	float n2 = texture(noise_tex, vec2(UV.x * 0.012 - TIME * 0.05, UV.y * 1.4 + u * 0.6)).r;
	float turb = mix(0.45, 1.35, n1) * mix(0.6, 1.3, n2);
	turb = mix(1.0, turb, smoothstep(0.02, 0.25, u));
	vec3 c = mix(hot.rgb, mid.rgb, smoothstep(0.0, mix(0.12, 0.25, boost), u));
	c = mix(c, cool.rgb, smoothstep(0.3, 0.95, u));
	float b = (core * (1.0 + boost * 0.8) + glow * (0.32 + boost * 0.2) * turb) * amt;
	// Down to exactly zero at the ribbon's sides, so no edge line ever shows.
	b *= 1.0 - smoothstep(0.55, 1.0, abs(v));
	if (holo < 0.5) {
		b *= mix(0.67,0.92,boost) * (1.0 - smoothstep(0.06,0.47,u));
	}
	if (holo > 0.5) {
		// Hologram trail: one colour, broken into travelling dashes.
		float dash = step(0.45, fract(UV.x * 0.3 - TIME * 1.5));
		float scan = 0.75 + 0.25 * sin(UV.y * 40.0);
		b = (core * 0.9 + glow * 0.22) * amt * mix(0.06, 1.0, dash) * scan;
		c = mix(hot.rgb, mid.rgb, u);
	}
	// Don't let the ribbon fill the screen when it passes right by the camera.
	b *= smoothstep(1.5, 6.0, length(VERTEX));
	ALBEDO = c * b * energy * soft_fade(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX);
	ALPHA = 1.0;
}
