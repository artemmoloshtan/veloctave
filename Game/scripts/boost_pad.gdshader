shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, shadows_disabled, depth_draw_never;
// Boost pad as runway lights: four short arrow plates leading into the 8 m trigger plate.
// A light chases along them towards the driving direction once per beat; a hit flashes them all.
// UV.x = metres across the pad, UV.y = metres along it (0 at the first plate).

uniform vec3 color : source_color = vec3(0.3, 0.95, 1.0);
uniform float width = 5.0;
uniform float chase = -1.0;   // beat phase 0..1; below 0 = steady (no music or steady lights)
uniform float flash = 0.0;    // 1 at a hit, decays

const float PLATE = 4.0;      // lead-in plate length (m)
const float PITCH = 6.0;      // plate spacing (m)
const float LAST_LEN = 8.0;   // trigger plate length (m)

void fragment() {
	float y = UV.y;
	float k = min(floor(y / PITCH), 4.0);
	float y0 = k * PITCH;
	float len = k < 3.5 ? PLATE : LAST_LEN;
	float ly = y - y0;
	float inside = step(0.0, ly) * step(ly, len);
	float cx = abs(UV.x - width * 0.5);
	// Arrows pointing forward, an outline, and a bright leading edge.
	float chev = fract((ly + cx * 0.9) / 2.6);
	float arrow = smoothstep(0.0, 0.1, chev) * (1.0 - smoothstep(0.34, 0.44, chev));
	float rim = max(step(width * 0.5 - 0.28, cx), max(1.0 - step(0.25, ly), step(len - 0.25, ly)));
	float shape = clamp(arrow * 0.6 + rim * 0.9, 0.0, 1.0) * inside;
	// Chase: a light runs from plate 0 to plate 4 over each beat.
	float lit = 0.75;
	if (chase >= 0.0) {
		float pos = chase * 5.0;
		lit = 0.35 + 1.9 * exp(-pow(k + 0.5 - pos, 2.0) * 1.6);
	}
	lit += 3.0 * flash;
	// The trigger plate always reads a little brighter.
	lit *= k > 3.5 ? 1.25 : 1.0;
	ALBEDO = color * shape * lit * 0.6;
	ALPHA = 1.0;
}
