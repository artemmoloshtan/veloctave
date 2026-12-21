shader_type spatial;
// Hologram projection of the pod: a see-through light shell in the opponent's colour with a
// bright fresnel rim, fine scan lines, contour rings, a scan plane sweeping from nose to tail,
// flicker, and the odd sideways glitch of a horizontal slice. Writes depth so the hull hides
// most of what is inside it; mix blending keeps overlapping layers from burning out to white.
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.3, 1.0, 0.6, 1.0);
uniform float core = 0.0;        // 1 on engine throats and amber lines
uniform float fade = 1.0;        // 0 = hidden (overlapping the player)
uniform float intensity = 1.0;
uniform float phase = 0.0;       // per-craft offset so they don't flicker in sync

varying vec3 mpos;

float hash(float n) { return fract(sin(n) * 43758.5453); }

void vertex() {
	mpos = VERTEX;
	// Glitch: a few times a second there is a chance that one slice jumps sideways for 1/12 s.
	float tick = floor((TIME + phase) * 12.0);
	float g = step(0.93, hash(tick * 1.31 + phase));
	float slice_y = mix(-0.4, 0.4, hash(tick * 2.7));
	float in_slice = step(abs(VERTEX.y - slice_y), 0.06 + 0.1 * hash(tick * 5.1));
	VERTEX.x += g * in_slice * (hash(tick * 9.3) - 0.5) * 0.35;
}

void fragment() {
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 2.4);
	// Fine horizontal scan lines in model space, faded out where they would alias.
	float ly = mpos.y * 30.0 - TIME * 1.2;
	float wy = fwidth(ly);
	float line = (1.0 - smoothstep(0.0, 0.18 + wy, abs(fract(ly) - 0.5) * 2.0)) * (1.0 - clamp(wy * 2.0, 0.0, 1.0));
	// Contour rings every 40 cm along the hull: reads like a wireframe at a distance.
	float lz = mpos.z * 2.5;
	float wz = fwidth(lz);
	float ring = smoothstep(0.9 - wz, 1.0, abs(fract(lz) - 0.5) * 2.0) * (1.0 - clamp(wz * 2.0, 0.0, 1.0));
	// Scan plane sweeping nose to tail every 2.2 s.
	float sweep_z = mix(-2.6, 3.4, fract((TIME + phase) / 2.2));
	float sweep = exp(-abs(mpos.z - sweep_z) * 9.0);
	float flicker = 0.88 + 0.12 * sin(TIME * 37.0 + phase * 7.0) * sin(TIME * 11.0 + phase);
	float a = 0.1 + rim * 0.8 + line * 0.14 + ring * 0.22 + sweep * 0.45;
	a = mix(a, 0.85, core);
	vec3 c = mix(tint.rgb, vec3(1.0), clamp(rim * 0.25 + sweep * 0.35 + core * 0.3, 0.0, 1.0));
	ALBEDO = c * (1.1 + rim * 0.8 + core * 1.2) * intensity;
	ALPHA = clamp(a * flicker * fade, 0.0, 0.95);
}
