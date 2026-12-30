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
// Light strips fixed to the glass (terraced block, AssetLib sets them): centre and half width of
// each group in the model's space. The windows behind them stay out of the visualiser.
uniform int strip_count = 0;
uniform vec4 strips[48];
uniform float strip_half_h = 0.0;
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

// The music's level at one place across a facade (0 = left, low notes .. 1 = right, high notes).
// Between two bands it blends, so every column of windows has its own level, not one of 16.
float viz_level(float h) {
	float x = clamp(h, 0.0, 1.0) * 16.0 - 0.5;
	float k = floor(x);
	return mix(audio_band(clamp(k, 0.0, 15.0)), audio_band(clamp(k + 1.0, 0.0, 15.0)), smoothstep(0.0, 1.0, x - k));
}
varying vec3 wpos;
varying vec3 wnorm;
// This building's own place and size, and the point on it in the model's own space. They must
// come from the vertex stage: in fragment() MODEL_MATRIX is the MultiMesh node's matrix (the
// middle of a whole group of towers, unscaled and unturned), not the single tower's. Reading
// it there put most towers entirely inside one music band, so all their windows pulsed as one.
varying vec3 lpos;
varying vec3 lnorm;
varying flat vec3 inst_org;
varying flat vec3 inst_scale;
varying float lod_in;
varying float lod_out;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 org = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	lpos = VERTEX;
	lnorm = NORMAL;
	inst_org = org;
	inst_scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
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
	if (style == 1 ) {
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
			// A lit room ends exactly at its own edge. The mask's soft edge spills a pixel into the
			// next room, which showed as a thin glowing line beside the visualiser's windows.
			vec2 rg = vec2(cell.x * 0.5, cell.y);
			vec2 rc = floor(rg) + 0.5;
			vec2 rs = sign(rg - rc);
			vec2 re = clamp((0.5 - abs(rg - rc)) / max(fwidth(rg), vec2(1e-4)), 0.0, 1.0);
			float own = textureLod(glass_mask, rc * vec2(0.0625, -0.0625), 0.0).b;
			float beside = textureLod(glass_mask, (rc + vec2(rs.x, 0.0)) * vec2(0.0625, -0.0625), 0.0).b;
			float above = textureLod(glass_mask, (rc + vec2(0.0, rs.y)) * vec2(0.0625, -0.0625), 0.0).b;
			float by_default = mix(mk.b, own * max(re.x, beside) * max(re.y, above), smoothstep(2.0, 4.0, px));
			lit = clamp(mix(mk_avg.b, by_default, sparse) + pick, 0.0, 1.0);
			vary = mix(mk_avg.a, mk.a, sparse);
		}
		// Audio visualiser: every window is one cell of an equaliser that spans the facade (low
		// notes on the left, high on the right, seen from outside). A window's column gives it
		// its place in the spectrum, its floor the level at which it lights; the topmost lit
		// window of a column brightens in proportion, so windows change one by one. Full level
		// is half the building's visible height, from where it comes out of the clouds.
		// Where windows are under about three pixels, cells of 2, 4, 8.. windows take their
		// place, separately across and up (a side seen edge-on is only squeezed across). Each is
		// still a cell with its own place, level and dark frame, so no facade ever becomes a
		// painted block. Rooms that are always lit stay out of it: the bars pass around them, and
		// they look the same whatever the music does.
		float viz_bar = 0.0;
		if (viz_size.y > 0.0) {
			vec3 nl = normalize(lnorm);
			vec3 tl = normalize(cross(up, nl) + vec3(1e-4, 0.0, 0.0));
			bool z_face = abs(nl.z) > abs(nl.x);
			// Window size in the model's space: masks are laid out there, the plain grid in metres.
			vec2 rsize = has_mask ? vec2(3.8) : vec2(3.8 / length(tl * inst_scale), 3.8 / inst_scale.y);
			float base_w = inst_org.y + viz_min.y * inst_scale.y;
			float height_w = viz_size.y * inst_scale.y;
			float bottom = max(base_w, cloud_y + 10.0);
			float clear_h = base_w + height_w - bottom;
			// Far away the bars may climb to three quarters of the tower above the clouds (not
			// half), so their heights still differ visibly on a skyline.
			float span = max(mix(0.75, 0.5, sparse) * clear_h, 30.0);
			vec2 g = vec2(cell.x * 0.5, cell.y);
			vec2 gw = max(fwidth(g), vec2(1e-4));
			vec2 oct = clamp(log2(gw * 3.0), vec2(0.0), vec2(6.0));
			vec2 oct_t = smoothstep(vec2(0.75), vec2(1.0), fract(oct));
			float bar_top = 0.0;
			float viz_cover = 0.0;
			for (int q = 0; q < 4; q++) {
				vec2 hi = vec2(float(q % 2), float(q / 2));
				vec2 wq = mix(1.0 - oct_t, oct_t, hi);
				float weight = wq.x * wq.y;
				if (weight <= 0.0) {
					continue;
				}
				vec2 size = exp2(floor(oct) + hi);   // windows per cell
				vec2 e = fract(g / size);
				vec2 ew = gw / size;
				// The cell's centre on the facade: its place in the spectrum and its height.
				vec2 off = (0.5 - e) * size * rsize;
				vec3 lc = lpos + tl * off.x + up * off.y;
				vec2 hv = (lc.xz - viz_min.xz) / max(viz_size.xz, vec2(0.01));
				float h = z_face ? (nl.z > 0.0 ? hv.x : 1.0 - hv.x) : (nl.x > 0.0 ? 1.0 - hv.y : hv.y);
				float rows = span / (size.y * rsize.y * inst_scale.y);   // cells in a full bar
				float row = (inst_org.y + lc.y * inst_scale.y - bottom) / span * rows;
				float on = clamp(viz_level(h) * rows - (row - 0.5), 0.0, 1.0) * step(-0.5, row);
				// Dark frame around each cell, blurred over a pixel, thinner up close.
				vec2 fm = mix(vec2(0.12, 0.15), vec2(0.07, 0.09), detail);
				vec2 pa = clamp((e - fm) / ew + 0.5, 0.0, 1.0) * clamp((1.0 - fm - e) / ew + 0.5, 0.0, 1.0);
				for (int s = 0; s < strip_count; s++) {
					vec3 to = strips[s].xyz - lc;
					if (abs(dot(to, nl)) < 1.0 && abs(dot(to, tl)) < strips[s].w + 0.4 * size.x * rsize.x
						&& abs(to.y) < strip_half_h + 0.4 * size.y * rsize.y) {
						on = 0.0;
					}
				}
				viz_bar += weight * on * pa.x * pa.y;
				viz_cover += weight * on;
				bar_top += weight * on * step(viz_level(h) * rows, row + 1.0);
			}
			// Only towers that rise clear of the clouds carry a visualiser.
			float clear = smoothstep(70.0, 110.0, clear_h);
			float free = clear * (1.0 - lit);
			viz_bar *= free;
			lit = lit * 0.55 + viz_bar * 0.85;
			vary = mix(vary, mix(0.5, hash(room + 8.1), sparse), clamp(viz_cover * free, 0.0, 1.0));
			vary = mix(vary, 1.0, bar_top * free * sparse);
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
		p_lit = has_mask ? mix(lit, viz_bar * 0.85, 0.45) : p_lit * 0.55 + viz_bar * 0.85;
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
