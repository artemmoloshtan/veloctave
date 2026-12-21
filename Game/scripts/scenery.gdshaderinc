// Scenery material. Bases fade into the cloud sea through an uneven, noise-driven height
// mask, so no hard intersection line shows. Emissive parts of the Blender models (lanterns,
// district windows, warm edges) brighten with the district glow at the second drop.
// style 1, glass facade (Megacity review render): rooms seen through the glass by interior
//   mapping (a few lit warm, the rest dark), a weak real reflection of the sky and sun on
//   the panes, and a fine mullion grid that fades out with distance.
// style 2, basalt (Frontier review render): lavender stone in uneven strata, peach on the
//   faces turned to the sun.

uniform vec3 albedo : source_color = vec3(0.2);
uniform float roughness = 0.8;
uniform float metallic = 0.0;
uniform float specular = 0.5;
uniform int style = 0;
uniform bool violet_moss = false;
uniform float window_bands = 0.0;        // style 1: share of lit windows (0..1 scale)
uniform vec3 window_color : source_color = vec3(1.0, 0.68, 0.38);
uniform float fade_height = 70.0;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform float emission_district = 0.0;   // extra brightness at full district glow
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
// VEL towers (Blender facade mask on UV0, linear RGBA8, 60.8 m tile = 32 panes x 16 floors):
// R frame coverage, G music selector (one byte per room), B rooms lit by default, A variation.
// Mipmapped, so far away it turns into the average of its rooms instead of twinkling.
uniform sampler2D glass_mask : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_mask = false;
// The model's box in its own space (AssetLib sets it): one audio visualiser per facade spans
// its width and rises from the visible bottom of the building to half its height.
uniform vec3 viz_min = vec3(0.0);
uniform vec3 viz_size = vec3(0.0);
// Per-instance distance range (SceneryManager sets it per band): begin, end (0 = none),
// fade-in width, fade-out width, in metres from the camera to each instance's origin.
// Outside the range an instance collapses in the vertex stage (no pixels, no pop from a
// whole cell switching at once). Fades are dithered in scenery_fade.gdshader only.
uniform vec4 lod_range = vec4(0.0);
global uniform vec3 lod_eye;
global uniform vec3 cloud_color;
global uniform float cloud_y;
global uniform float district_glow;
global uniform vec3 sky_top;
global uniform vec3 sky_hor;
global uniform vec3 sun_dir;
global uniform vec3 sun_tint;
// City probe: six 90-degree views of the district baked at run time into a 3 x 2 atlas.
// probe_center.xyz is where they were taken, .w the radius of the parallax sphere (0 = none).
// The previous bake stays for a cross-fade (probe_mix 0 = previous, 1 = current), so a new
// bake never swaps every reflection at once.
global uniform sampler2D probe_atlas : filter_linear, repeat_disable;
global uniform vec4 probe_center;
global uniform sampler2D probe_atlas_prev : filter_linear, repeat_disable;
global uniform vec4 probe_center_prev;
global uniform float probe_mix;
// Music spectrum, 16 bands low to high (AudioViz), and their mean.
global uniform vec4 audio_bands_0;
global uniform vec4 audio_bands_1;
global uniform vec4 audio_bands_2;
global uniform vec4 audio_bands_3;
global uniform float audio_level;

float audio_band(float k) {
	int i = int(k);
	vec4 q = i < 4 ? audio_bands_0 : (i < 8 ? audio_bands_1 : (i < 12 ? audio_bands_2 : audio_bands_3));
	int j = i % 4;
	return j == 0 ? q.x : (j == 1 ? q.y : (j == 2 ? q.z : q.w));
}

// One equaliser column when a facade shows n columns (n = 1, 2, 4, 8 or 16): the loudest of the
// bands it groups. With a single column the tower plays its own band, so towers still differ.
float viz_column(float h, float n, float own) {
	if (n < 1.5) {
		return audio_band(own);
	}
	float per = 16.0 / n;
	float k0 = clamp(floor(h * n), 0.0, n - 1.0) * per;
	float m = 0.0;
	for (float k = 0.0; k < per; k += 1.0) {
		m = max(m, audio_band(k0 + k));
	}
	return m;
}

varying vec3 wpos;
varying vec3 wnorm;
varying float lod_in;
varying float lod_out;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 org = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float dd = distance(org, lod_eye);
	lod_in = lod_range.x <= 0.0 ? 1.0 : (lod_range.z > 0.0 ? clamp((dd - lod_range.x) / lod_range.z, 0.0, 1.0) : step(lod_range.x, dd));
	lod_out = lod_range.y <= 0.0 ? 1.0 : (lod_range.w > 0.0 ? 1.0 - clamp((dd - lod_range.y) / lod_range.w, 0.0, 1.0) : 1.0 - step(lod_range.y, dd));
	if (lod_in <= 0.0 || lod_out <= 0.0) {
		VERTEX = vec3(0.0);
	}
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float grid_line(float f, float w) {
	float d = min(f, 1.0 - f);
	float fw = fwidth(f) + 1e-4;
	return 1.0 - smoothstep(w - fw, w + fw, d);
}


// ---- glass reflections -------------------------------------------------------------------
// Sky seen in a pane: horizon to zenith gradient, the cloud sea below, and the sun.
vec3 glass_sky(vec3 r) {
	vec3 c;
	if (r.y >= 0.0) {
		c = mix(sky_hor, sky_top, pow(clamp(r.y, 0.0, 1.0), 0.6));
	} else {
		c = mix(sky_hor * 0.8, cloud_color * 0.55, smoothstep(0.0, 0.25, -r.y));
	}
	// Low in the reflection a tower mostly sees the other towers of the street, not open sky.
	c *= mix(0.4, 1.0, smoothstep(-0.05, 0.3, r.y));
	float sd = max(dot(r, normalize(sun_dir)), 0.0);
	c += sun_tint * (pow(sd, 400.0) * 3.0 + pow(sd, 24.0) * 0.12) * step(-0.02, r.y);
	return c;
}

// Look up the baked district views (3 x 2 atlas: +X -X +Y / -Y +Z -Z by camera forward).
// Cubic B-spline filtering from four bilinear taps: magnified, the 256 px probe views read
// as soft blur instead of the stepped texel edges plain bilinear shows. Slightly blurry by
// design, and much cheaper than rendering the probe at a higher resolution.
vec3 sample_cubic(sampler2D tex, vec2 uv) {
	vec2 size = vec2(textureSize(tex, 0));
	vec2 inv = 1.0 / size;
	vec2 st = uv * size - 0.5;
	vec2 i = floor(st);
	vec2 f = st - i;
	vec2 f2 = f * f;
	vec2 f3 = f2 * f;
	vec2 w0 = (1.0 - 3.0 * f + 3.0 * f2 - f3) / 6.0;
	vec2 w1 = (4.0 - 6.0 * f2 + 3.0 * f3) / 6.0;
	vec2 w2 = (1.0 + 3.0 * f + 3.0 * f2 - 3.0 * f3) / 6.0;
	vec2 w3 = f3 / 6.0;
	vec2 g0 = w0 + w1;
	vec2 g1 = w2 + w3;
	vec2 h0 = (i - 0.5 + w1 / g0) * inv;
	vec2 h1 = (i + 1.5 + w3 / g1) * inv;
	vec3 a = textureLod(tex, vec2(h0.x, h0.y), 0.0).rgb;
	vec3 b = textureLod(tex, vec2(h1.x, h0.y), 0.0).rgb;
	vec3 c = textureLod(tex, vec2(h0.x, h1.y), 0.0).rgb;
	vec3 d = textureLod(tex, vec2(h1.x, h1.y), 0.0).rgb;
	return mix(mix(a, b, g1.x / (g0.x + g1.x)), mix(c, d, g1.x / (g0.x + g1.x)), g1.y / (g0.y + g1.y));
}


vec3 probe_face(sampler2D atlas, vec3 d) {
	vec3 a = abs(d);
	int face;
	vec3 fwd; vec3 rgt; vec3 up;
	if (a.x >= a.y && a.x >= a.z) {
		face = d.x > 0.0 ? 0 : 1;
	} else if (a.y >= a.z) {
		face = d.y > 0.0 ? 2 : 3;
	} else {
		face = d.z > 0.0 ? 4 : 5;
	}
	// Must match world_fx.gd PROBE_FACES (camera forward, up). right = forward x up.
	if (face == 0) { fwd = vec3(1, 0, 0); up = vec3(0, 1, 0); }
	else if (face == 1) { fwd = vec3(-1, 0, 0); up = vec3(0, 1, 0); }
	else if (face == 2) { fwd = vec3(0, 1, 0); up = vec3(0, 0, 1); }
	else if (face == 3) { fwd = vec3(0, -1, 0); up = vec3(0, 0, -1); }
	else if (face == 4) { fwd = vec3(0, 0, 1); up = vec3(0, 1, 0); }
	else { fwd = vec3(0, 0, -1); up = vec3(0, 1, 0); }
	rgt = cross(fwd, up);
	float z = dot(d, fwd);
	vec2 uv = vec2(dot(d, rgt), dot(d, up)) / max(z, 1e-4);
	// Keep the 4 x 4 texel cubic footprint inside this face's cell.
	uv = clamp(vec2(0.5 + 0.5 * uv.x, 0.5 - 0.5 * uv.y), vec2(0.012), vec2(0.988));
	vec2 cell = vec2(float(face % 3), float(face / 3));
	return sample_cubic(atlas, (cell + uv) / vec2(3.0, 2.0));
}

vec3 probe_dir(vec4 pc, vec3 p, vec3 r) {
	// Parallax: find where the ray leaves a sphere around the bake point, look that way.
	vec3 oc = p - pc.xyz;
	float b = dot(oc, r);
	float c = dot(oc, oc) - pc.w * pc.w;
	float disc = b * b - c;
	if (c < 0.0 && disc > 0.0) {
		return normalize(oc + r * (-b + sqrt(disc)));
	}
	return r;
}

vec3 glass_probe(vec3 p, vec3 r, vec3 sky) {
	vec3 cur = probe_center.w > 0.0 ? probe_face(probe_atlas, probe_dir(probe_center, p, r)) : sky;
	if (probe_mix >= 0.999) {
		return cur;
	}
	vec3 prev = probe_center_prev.w > 0.0 ? probe_face(probe_atlas_prev, probe_dir(probe_center_prev, p, r)) : sky;
	return mix(prev, cur, probe_mix);
}

void fragment() {
#ifdef LOD_DITHER
	// Cross-fade between two detail levels: complementary screen-space dither, so the
	// outgoing and incoming meshes share the pixels with no transparency sorting.
	float dth = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (dth < 1.0 - lod_in || dth >= lod_out) {
		discard;
	}
#endif
	float n = texture(noise_tex, wpos.xz / 340.0).r;
	float top = cloud_y + fade_height * (0.45 + n);
	float fade = 1.0 - smoothstep(cloud_y - 4.0, top, wpos.y);
	vec3 nw = normalize(wnorm);
	vec3 col = albedo;
	vec3 emit = vec3(0.0);
	float rough = roughness;
	float spec = specular;
	float metal = metallic;
	vec3 nrm_w = nw;
	if (style == 1) {
		// Glass you see into, not a mirror. Each window opens onto a room drawn by interior
		// mapping: the view ray is traced into a 3.8 x 3.8 x 5 m box behind the pane, so back
		// wall, side walls, floor and ceiling shift with parallax as you fly past. A few rooms
		// are lit warm, the rest are dark. On top sits a real but weak glass reflection
		// (dielectric, about 4% head-on rising to a sheen at grazing angles, softened by a
		// little roughness), so the sky and the sun read on the towers without turning whole
		// faces into flat grey or blinding panels. Mullions and room detail fade out with
		// distance, before they can shimmer.
		float vert = smoothstep(0.55, 0.85, 1.0 - abs(nw.y));
		vec3 up = vec3(0.0, 1.0, 0.0);
		vec3 tang = normalize(cross(up, nw) + vec3(1e-4, 0.0, 0.0));
		float ux = dot(wpos, tang);
		vec2 cell = vec2(ux / 1.9, wpos.y / 3.8);
		vec4 mk = vec4(0.0);
		if (has_mask) {
			// Mask UVs run along the facade (same direction as tang) and down the image as the
			// facade goes up, so panes count up and to the right like the world-space grid.
			cell = vec2(UV.x * 32.0, -UV.y * 16.0);
			mk = texture(glass_mask, UV);
		}
		vec2 f = fract(cell);
		vec2 id = floor(cell);
		// Pixels per window: fade fine detail before it aliases.
		float px = 1.0 / max(max(fwidth(cell.x), fwidth(cell.y) * 0.5), 1e-4);
		float detail = smoothstep(5.0, 14.0, px);
		// Below about two pixels per window, single lit windows can no longer be drawn
		// steadily: they land on different pixels each frame and twinkle. There the facade
		// shows the average of its rooms instead.
		float sparse = smoothstep(0.9, 2.4, px);
		// The mask's own average (its smallest mip): where windows are too small or too
		// edge-on to draw (a tower side seen at a grazing angle squeezes them past what
		// anisotropic filtering can hold), frames and lit rooms blend to it instead of crawling
		// as flickering vertical and horizontal lines.
		vec4 mk_avg = has_mask ? textureLod(glass_mask, vec2(0.5), 11.0) : vec4(0.0);
		float mull = has_mask ? mix(mk_avg.r, mk.r, detail) * vert : max(grid_line(f.x, 0.045), grid_line(f.y, 0.07)) * vert * detail;
		vec3 v = normalize(wpos - CAMERA_POSITION_WORLD);
		// Room: two windows wide.
		vec2 room = vec2(floor(id.x / 2.0), id.y);
		float rh = hash(room);
		float lit = step(1.0 - window_bands * (0.06 + 0.05 * district_glow), rh);
		lit *= step(0.45, hash(vec2(room.x * 0.37, floor(room.y / 6.0))) + district_glow * 0.3);
		float vary = hash(room + 8.1);
		if (has_mask) {
			// Default rooms (B), plus rooms the music switches on as the district glows (G below
			// the glow threshold). Far away the threshold fades to the share of rooms it picks.
			float thr = 0.1 * district_glow;
			float pick = 1.0 - smoothstep(thr - 0.004, thr + 0.004, mk.g);
			pick = mix(thr, pick, sparse) * step(0.001, thr);
			lit = clamp(mix(mk_avg.b, mk.b, sparse) + pick, 0.0, 1.0);
			vary = mix(mk_avg.a, mk.a, sparse);
		}
		// Audio visualiser: one equaliser per facade. Its width is split into the 16 music bands
		// (low on the left, high on the right, seen from outside); each room column lights from
		// the building's visible bottom (its base or the cloud tops) up to its band's level,
		// where full level is half the building's visible height. Up close every room is judged at
		// its centre so the bars move in whole rooms. As rooms shrink towards a pixel (far away,
		// or a side seen edge-on near the screen edge) the bars switch to soft edges measured
		// per pixel instead, so they still read as bars and never turn into one pulsing block.
		float viz_bar = 0.0;
		if (viz_size.y > 0.0) {
			vec3 c0 = MODEL_MATRIX[0].xyz;
			vec3 c1 = MODEL_MATRIX[1].xyz;
			vec3 c2 = MODEL_MATRIX[2].xyz;
			vec3 org = MODEL_MATRIX[3].xyz;
			vec3 rc = wpos + tang * ((0.5 - fract(id.x / 2.0 + f.x / 2.0)) * 3.8) + vec3(0.0, (0.5 - f.y) * 3.8, 0.0);
			vec3 dl = rc - org;
			vec3 lc = vec3(dot(c0, dl) / dot(c0, c0), dot(c1, dl) / dot(c1, c1), dot(c2, dl) / dot(c2, c2));
			vec3 nl = vec3(dot(c0, nw) / length(c0), dot(c1, nw) / length(c1), dot(c2, nw) / length(c2));
			float hx = (lc.x - viz_min.x) / max(viz_size.x, 0.01);
			float hz = (lc.z - viz_min.z) / max(viz_size.z, 0.01);
			bool z_face = abs(nl.z) > abs(nl.x);
			float hpos = z_face ? (nl.z > 0.0 ? hx : 1.0 - hx) : (nl.x > 0.0 ? 1.0 - hz : hz);
			float band = clamp(floor(hpos * 16.0), 0.0, 15.0);
			// The same position for this pixel itself (not its room's centre).
			vec3 dp = wpos - org;
			float pxf = (dot(c0, dp) / dot(c0, c0) - viz_min.x) / max(viz_size.x, 0.01);
			float pzf = (dot(c2, dp) / dot(c2, c2) - viz_min.z) / max(viz_size.z, 0.01);
			float hpos_p = z_face ? (nl.z > 0.0 ? pxf : 1.0 - pxf) : (nl.x > 0.0 ? 1.0 - pzf : pzf);
			float base_w = org.y + viz_min.y * length(c1);
			float height_w = viz_size.y * length(c1);
			// Bottom: where the building comes out of the clouds. Top: halfway from there to its roof.
			float bottom = max(base_w, cloud_y + 10.0);
			float top = max(bottom + 0.5 * (base_w + height_w - bottom), bottom + 30.0);
			float fr = (rc.y - bottom) / (top - bottom);
			float lvl = audio_band(band);
			float bar = step(0.0, fr) * step(fr, lvl);
			float bar_top = bar * step(lvl - 3.8 / (top - bottom), fr);
			// Soft, per-pixel bar for when rooms are too small to judge one by one. A facade keeps
			// as many columns as are at least three pixels wide (16, 8, 4, 2 or 1), each the
			// loudest of the bands it groups, with a one-pixel dark gap between columns, so a far
			// skyline (the menu view) still reads as an equaliser and never as one lit block.
			// Far away the bars may climb to three quarters of the tower above the clouds (not
			// half), so their heights still differ visibly on a skyline seen from a distance.
			float top_p = mix(bottom + 0.75 * (base_w + height_w - bottom), top, sparse);
			float fr_p = (wpos.y - bottom) / max(top_p - bottom, 1.0);
			float wv = max(fwidth(fr_p), 1e-4);
			float wh = max(fwidth(hpos_p * 16.0), 1e-4);
			float l2 = log2(clamp(16.0 / (3.0 * wh), 1.0, 16.0));
			float n0 = exp2(floor(l2));
			float n1 = min(n0 * 2.0, 16.0);
			float tower_band = clamp(floor(hash(floor(org.xz * 0.1)) * 16.0), 0.0, 15.0);
			float hp = clamp(hpos_p, 0.0, 0.9999);
			float t_n = smoothstep(0.75, 1.0, fract(l2));
			float bar_p = 0.0;
			for (int q = 0; q < 2; q++) {
				float n = q == 0 ? n0 : n1;
				float lvl_c = viz_column(hp, n, tower_band);
				float bc = clamp((lvl_c - fr_p) / wv + 0.5, 0.0, 1.0) * clamp(fr_p / wv + 0.5, 0.0, 1.0);
				float e = fract(hpos_p * n);
				float gap = n > 1.5 ? clamp(min(e, 1.0 - e) / max(fwidth(hpos_p * n), 1e-4) - 0.5, 0.0, 1.0) : 1.0;
				bar_p += bc * gap * (q == 0 ? 1.0 - t_n : t_n);
			}
			// Lit rooms, not a painted block: each room shows its pane with a dark frame around
			// it, blurred over a pixel; once a room is under about two pixels the frame fades to
			// its average share of the room.
			float ru = fract(cell.x * 0.5);
			float wu = max(fwidth(cell.x * 0.5), 1e-4);
			float wr = max(fwidth(cell.y), 1e-4);
			float pane_u = clamp((ru - 0.12) / wu + 0.5, 0.0, 1.0) * clamp((0.88 - ru) / wu + 0.5, 0.0, 1.0);
			float pane_v = clamp((f.y - 0.18) / wr + 0.5, 0.0, 1.0) * clamp((0.86 - f.y) / wr + 0.5, 0.0, 1.0);
			float pane = mix(pane_u * pane_v, 0.76 * 0.68, smoothstep(0.3, 0.6, max(wu, wr)));
			viz_bar = mix(bar_p * pane, bar, sparse);
			// Only towers that rise well clear of the clouds carry a visualiser. On a low block
			// (the terraces by the start) the 30 m minimum band covered the whole visible
			// facade, so every window pulsed with the music at once.
			float clear_h = base_w + height_w - bottom;
			viz_bar *= smoothstep(70.0, 110.0, clear_h);
			bar_top *= step(110.0, clear_h);
			lit = max(lit * 0.55, viz_bar * 0.85);
			vary = mix(vary, 1.0, bar_top * sparse);
		}
		// Ray into the room, in room space (x along the facade, y up, z into the building).
		vec3 d = vec3(dot(v, tang), v.y, dot(v, -nw));
		d.z = max(d.z, 0.05);
		vec3 o = vec3(fract(id.x / 2.0 + f.x / 2.0) * 3.8, f.y * 3.8, 0.0);
		vec3 dims = vec3(3.8, 3.8, 5.0 + 2.0 * hash(room + 1.3));
		// The divisor keeps the sign of the side the ray heads for. (A tiny component used to be
		// replaced by +1e-4 whatever its sign, which gave a huge negative distance and a blown-out
		// room: one-pixel white dashes along the horizon row, and vertical ones where you look
		// straight at a facade.)
		vec2 sg = vec2(d.x >= 0.0 ? 1.0 : -1.0, d.y >= 0.0 ? 1.0 : -1.0);
		vec2 dd = sg * max(abs(d.xy), vec2(1e-4));
		vec3 tw = vec3((sg.x > 0.0 ? dims.x - o.x : -o.x) / dd.x,
			(sg.y > 0.0 ? dims.y - o.y : -o.y) / dd.y,
			dims.z / d.z);
		float t_hit = max(min(tw.x, min(tw.y, tw.z)), 0.0);
		vec3 h = o + d * t_hit;
		h.z = clamp(h.z, 0.0, dims.z);
		float shade;
		if (t_hit == tw.z) {
			shade = 0.75;                                  // back wall
		} else if (t_hit == tw.y) {
			shade = sg.y > 0.0 ? 1.0 : 0.35;                // ceiling (lamp side) or floor
		} else {
			shade = 0.55;                                  // side walls
		}
		shade *= 1.0 - 0.45 * (h.z / dims.z);              // deeper is darker
		// Blinds on some rooms cover the top of the window.
		// Blind edge blurred over a pixel so it can't flicker as a horizontal line.
		float bw = max(fwidth(f.y), 1e-4);
		float blind = step(0.6, hash(room + 4.7)) * clamp((f.y - (1.0 - 0.25 - 0.5 * hash(room + 2.2))) / bw + 0.5, 0.0, 1.0) * detail;
		vec3 warm = window_color * mix(0.65, 1.25, vary);
		vec3 interior = mix(vec3(0.012, 0.014, 0.02) * shade, warm * shade * (1.0 + 1.0 * district_glow), lit);
		interior = mix(interior, mix(vec3(0.02, 0.022, 0.03), warm * 0.55, lit), blind);
		// Far away a window is a few pixels: use its average instead of the traced room.
		vec3 avg = mix(vec3(0.012, 0.014, 0.02), warm * 0.6 * (1.0 + district_glow), lit);
		interior = mix(avg, interior, detail);
		float p_lit = has_mask ? lit : clamp(window_bands * (0.06 + 0.05 * district_glow), 0.0, 1.0)
			* clamp(0.55 + 0.3 * district_glow, 0.0, 1.0);
		p_lit = max(p_lit * 0.55, viz_bar * 0.85);
		vec3 mean_room = mix(vec3(0.012, 0.014, 0.02), window_color * 0.6 * (1.0 + district_glow), p_lit);
		interior = mix(mean_room, interior, sparse);
		float fres = pow(1.0 - clamp(dot(-v, nw), 0.0, 1.0), 5.0);
		float glass = vert * (1.0 - mull);
		col = mix(albedo, vec3(0.15, 0.17, 0.22), mull);
		col = mix(col, vec3(0.02, 0.024, 0.032), glass);   // what little light the pane scatters
		metal = 0.0;
		rough = mix(0.5, 0.09, glass);
		spec = mix(0.5, 0.5, glass);
		// Reflections of the real city (see CityProbe): the reflection is drawn here, not by the
		// engine, so it looks the same in every renderer. Coated curtain-wall glass (F0 0.14).
		// Each pane sits a little off true, which only shows in the sun's glint; the towers in
		// the reflection come from the facade's true plane, so they never break into steps.
		vec2 pid = floor(cell);
		vec3 pn = nw + tang * ((hash(pid + 3.1) - 0.5) * 0.03 + (f.x - 0.5) * 0.02)
			+ up * ((hash(pid + 9.7) - 0.5) * 0.02 + (f.y - 0.5) * 0.01);
		pn = normalize(mix(nw, pn, detail));
		vec3 r = reflect(v, pn);
		float ndv = clamp(dot(-v, pn), 0.0, 1.0);
		float f0 = 0.14;
		float fr = f0 + (1.0 - f0) * pow(1.0 - ndv, 5.0);
		vec3 rc = reflect(v, nw);
		vec3 sky = glass_sky(rc);
		float sd = max(dot(r, normalize(sun_dir)), 0.0);
		// The sun glint, per pane, fades out with the pane detail so it cannot sparkle.
		vec3 refl = glass_probe(wpos, rc, sky) + sun_tint * pow(sd, 400.0) * 3.0 * step(-0.02, r.y) * detail;
		refl = mix(mix(sky, refl, 0.75), refl, sparse);
		// Coated glass tints what it reflects (cool grey-blue) and never mirrors a bright sky
		// at full strength, so the towers keep their dark body at sunrise and sunset.
		refl *= vec3(0.62, 0.7, 0.78);
		refl = refl / (1.0 + 0.6 * refl);
		// Rooms behind lit windows still show through; dark rooms leave a mirror.
		emit += glass * (interior * (1.0 - 0.6 * fr) + refl * fr * 1.3);
		spec = mix(spec, 0.0, glass);                      // no second (engine) reflection on top
		rough = mix(rough, 0.6, glass);
	} else if (style == 2) {
		float strata = texture(noise_tex, vec2(wpos.y / 11.0, (wpos.x + wpos.z) / 900.0)).r;
		float grain = texture(noise_tex, wpos.xz / 23.0 + wpos.y / 31.0).r;
		col = albedo * (0.78 + 0.42 * strata) * (0.9 + 0.2 * grain);
		float sunk = clamp(dot(nw, normalize(sun_dir)), 0.0, 1.0);
		col = mix(col, vec3(0.86, 0.64, 0.62) * sun_tint, sunk * 0.45);
		col = mix(col, col * vec3(0.8, 0.82, 1.0), clamp(-nw.y, 0.0, 1.0) * 0.5);
		// P07. The same world coordinates survive every LOD change. The height term
		// favours the humid belt above the cloud sea. The separate raised layer only runs in the near band.
		if (violet_moss) {
			float shade = 1.0 - smoothstep(-0.25, 0.16, dot(nw, normalize(sun_dir)));
			float ledge = smoothstep(-0.08, 0.32, nw.y);
			float height_m = wpos.y - cloud_y;
			float humid = smoothstep(38.0, 72.0, height_m) * (1.0 - smoothstep(153.0, 228.0, height_m));
			float tuft = 0.64 * grain + 0.23 * strata + 0.13 * n;
			float nearby = 1.0 - smoothstep(180.0, 480.0, distance(CAMERA_POSITION_WORLD, wpos));
			// Only high peaks in the noise survive, with unbroken stone between colonies.
			float island = smoothstep(0.46, 0.63, n * 0.54 + strata * 0.46);
			float coverage = smoothstep(0.56, 0.68, tuft) * island * shade * ledge * humid * nearby;
			vec3 moss = mix(vec3(0.063, 0.007, 0.15), vec3(0.39, 0.053, 0.81), smoothstep(0.37, 0.78, grain));
			col = mix(col, moss, coverage);
			rough = mix(rough, 0.98, coverage);
			spec = mix(spec, 0.14, coverage);
		}
	}
	// Into the cloud sea the base takes on the clouds' own look: their colour, matte, and lit
	// like a cloud top (facing up) rather than a lit wall, so no pale column shows where a
	// tower stands in thin cloud.
	ALBEDO = mix(col, cloud_color, fade);
	ROUGHNESS = mix(rough, 1.0, fade);
	METALLIC = mix(metal, 0.0, fade);
	SPECULAR = mix(spec, 0.0, fade);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(mix(nrm_w, vec3(0.0, 1.0, 0.0), fade)), 0.0)).xyz);
	// Thin light strips (crown lines, edge lights) get narrower than a pixel in the distance and
	// then land on different pixels each frame. Spread their light instead: past about 0.5 m
	// per pixel, they dim in step with the share of the pixel they cover.
	float foot = length(fwidth(wpos));
	float cover = clamp(0.55 / max(foot, 1e-3), 0.3, 1.0);
	emit += emission_color * emission_energy * (1.0 + emission_district * district_glow) * cover;
	EMISSION = emit * (1.0 - fade);
}
