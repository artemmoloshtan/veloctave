shader_type spatial;
// Volumetric cloud sea (not interactive, always moving).
//
// The clouds are a height field: three scales of noise (banks, billows, puffs), warped by a
// fourth so the billows slowly swirl, give the cloud-top height at every point. Below that
// height the cloud is dense; above it the air is clear. The shader is drawn on a large plane
// at the top of the cloud layer and marches each view ray down through the layer:
//  - above the clouds it takes big steps (the height field tells it how far it can safely go),
//  - inside them it takes short steps, lights each one and adds it up (Beer-Lambert),
//  - it stops at whatever is already drawn there (scenery standing in the clouds) or at the
//    floor plane, which shows through the gaps as darker cloud further down.
// Lighting is cheap and stylised: the sun is blocked by cloud found along the sun direction,
// cloud is darker the lower it sits, and it glows when you look towards the sun.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D noise_a : repeat_enable, filter_linear_mipmap;   // smooth FBM
uniform sampler2D noise_b : repeat_enable, filter_linear_mipmap;   // billowy FBM
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

global uniform vec3 cloud_color;
global uniform vec3 cloud_shadow;
global uniform vec3 cloud_far;
global uniform float cloud_time;

uniform vec3 sun_dir = vec3(0.3, 0.45, 0.6);      // towards the sun
uniform vec3 sun_col = vec3(1.0, 0.86, 0.72);
uniform vec3 sky_col = vec3(0.5, 0.6, 0.8);
uniform float base_y = -15.0;                     // floor of the cloud layer
uniform float thickness = 70.0;                   // height of the tallest billows above the floor
uniform float softness = 11.0;                    // metres over which a cloud edge goes from clear to dense
uniform float density = 0.11;                     // extinction per metre inside the cloud
uniform int steps = 28;                           // march iterations (quality)
uniform float max_march = 2600.0;
uniform float far_start = 3500.0;
uniform float far_end = 12000.0;
uniform vec2 wind = vec2(4.0, 1.5);               // m/s drift of the whole sea
uniform float swirl = 160.0;                      // how far (m) the slow warp pushes the billows
uniform float glow = 0.0;                         // extra glow on the tops (music events)

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Ray-marched texture reads have no reliable screen derivatives, so the mip level is chosen
// from the size of one pixel at the current distance (`fp`, metres) and the texel size.
float n_a(vec2 uv, float texel_m, float fp) { return textureLod(noise_a, uv, clamp(log2(fp / texel_m), 0.0, 8.0)).r; }
float n_b(vec2 uv, float texel_m, float fp) { return textureLod(noise_b, uv, clamp(log2(fp / texel_m), 0.0, 9.0)).r; }

// Cloud-top height at xz. `detail` adds the small puffs (skipped for lighting taps).
// `fp` is the footprint of one pixel in metres at this point.
float surface(vec2 xz, bool detail, float fp) {
	float t = cloud_time;
	vec2 drift = wind * t;
	// Slow warp: two very large noise taps move the billows sideways, so they swirl.
	vec2 wq = (xz - drift * 0.6) / 3800.0;
	vec2 warp = vec2(n_a(wq + vec2(0.0, t * 0.0011), 15.0, fp), n_a(wq.yx + vec2(0.37, -t * 0.0009), 15.0, fp)) - 0.5;
	vec2 p = xz - drift + warp * swirl;
	float banks = n_a(p / 2600.0, 10.0, fp);
	float billows = n_b(p / 900.0 + vec2(t * 0.0012, 0.0), 1.8, fp);
	float h = banks * 0.62 + billows * 0.46;
	if (detail) {
		float puffs = n_b((xz - drift * 1.35) / 320.0 + vec2(0.0, t * 0.004), 0.6, fp);
		h += (puffs - 0.5) * 0.12;
	}
	h = smoothstep(0.38, 1.02, h);
	// Round the tops so billows read as soft domes rather than ridges.
	h = sqrt(h);
	return base_y + h * thickness;
}

float hg(float c, float g) {
	float g2 = g * g;
	return (1.0 - g2) / (4.0 * PI * pow(1.0 + g2 - 2.0 * g * c, 1.5));
}

void fragment() {
	vec3 ro = CAMERA_POSITION_WORLD;
	vec3 rd = normalize(wpos - ro);
	float top_y = base_y + thickness;
	// Where the ray enters and leaves the layer.
	float t0 = 0.0;
	if (ro.y > top_y) {
		if (rd.y >= -0.0001) { discard; }
		t0 = (top_y - ro.y) / rd.y;
	}
	float t1 = rd.y < -0.0001 ? (base_y - ro.y) / rd.y : 1e7;
	// Stop at whatever is already drawn (scenery standing in the clouds, the floor).
	float depth = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 ndc = vec4(SCREEN_UV * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
#else
	vec4 ndc = vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
#endif
	vec4 vp = INV_PROJECTION_MATRIX * ndc;
	float scene_t = length(vp.xyz / vp.w);
	t1 = min(min(t1, scene_t), t0 + max_march);
	if (t1 <= t0) { discard; }

	float dist0 = t0;
	// Fewer steps far away, where the sea is a few pixels tall anyway.
	int n = int(mix(float(steps), float(steps) * 0.4, smoothstep(far_start * 0.5, far_end, dist0)));
	// Per-pixel jitter breaks up step banding.
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));

	// Size of one pixel (m) per metre of distance, stretched at grazing angles.
	float px_per_m = 1.3 / VIEWPORT_SIZE.y / max(abs(rd.y), 0.12);
	vec3 L = normalize(sun_dir);
	float cos_sun = dot(rd, L);
	float phase = mix(hg(cos_sun, 0.6), hg(cos_sun, -0.2), 0.35) * 4.0 * PI;
	vec3 acc = vec3(0.0);
	float T = 1.0;
	// Less jitter where little cloud lies in front of the scenery (the contact edge): there the
	// per-pixel offset decided on its own whether a pixel got cloud, and the edge sparkled.
	float t = t0 + jitter * clamp((t1 - t0) / 30.0, 0.15, 1.0);
	float inside_step = 3.0 + dist0 * 0.004;
	for (int i = 0; i < 64; i++) {
		if (i >= n || t >= t1 || T < 0.02) { break; }
		vec3 p = ro + rd * t;
		float fp = t * px_per_m;
		float s = surface(p.xz, dist0 < 2500.0, fp);
		float h = p.y - s;
		if (h > 0.0) {
			// Clear air: jump as far as the height field allows (slopes are gentle).
			t += max(h / (abs(rd.y) + 0.45), inside_step);
			continue;
		}
		float d = clamp(-h / softness, 0.0, 1.0) * density;
		// Sun: is there cloud between this point and the sun? Two taps along the sun direction.
		vec3 q1 = p + L * 14.0;
		vec3 q2 = p + L * 48.0;
		float o1 = clamp((surface(q1.xz, false, fp) - q1.y) / 10.0, 0.0, 1.0);
		float o2 = clamp((surface(q2.xz, false, fp * 2.0) - q2.y) / 16.0, 0.0, 1.0);
		float sunlit = exp(-(o1 * 1.8 + o2 * 1.1 + clamp(-h / 25.0, 0.0, 1.0) * 1.2));
		float hf = clamp((p.y - base_y) / thickness, 0.0, 1.0);
		vec3 amb = mix(cloud_shadow, cloud_color, pow(hf, 0.8)) * mix(vec3(1.0), sky_col * 1.4, 0.25);
		vec3 lit = cloud_color * sun_col * sunlit * (0.42 + 0.45 * phase);
		// Powder: thin edges catch more light than the dense core.
		float powder = 1.0 - exp(-clamp(-h, 0.0, 40.0) * 0.12);
		vec3 col = amb * 0.58 + lit * mix(0.65, 1.0, powder) + cloud_color * glow * hf * hf;
		// The last step stops exactly at the scenery behind, so where a tower stands in the
		// clouds the edge is smooth instead of a speckle that crawls as the camera moves.
		float dt = min(inside_step * (1.0 + float(i) * 0.06), t1 - t);
		float a = 1.0 - exp(-d * dt);
		acc += T * a * col;
		T *= 1.0 - a;
		t += dt;
	}
	float alpha = 1.0 - T;
	vec3 col = acc / max(alpha, 1e-4);
	// Far away the sea melts into the horizon colour and becomes fully opaque.
	float f = smoothstep(far_start, far_end, dist0);
	col = mix(col, cloud_far, f);
	alpha = mix(alpha, 1.0, f);
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
