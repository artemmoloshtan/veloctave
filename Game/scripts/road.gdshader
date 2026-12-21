shader_type spatial;
render_mode cull_disabled;

// UV.x = lateral metres (-half_width..half_width), UV.y = distance s in metres.
uniform float half_width = 11.0;
uniform float finish_s = 6198.0;
uniform vec3 base_color : source_color = vec3(0.085, 0.095, 0.125);
uniform vec3 seam_color : source_color = vec3(0.03, 0.035, 0.05);
uniform vec3 edge_color : source_color = vec3(0.3, 0.9, 1.0);
uniform float seam_spacing = 12.0;
uniform float edge_glow = 2.6;
uniform float final_mix = 0.0;
varying vec3 edge_col;
global uniform vec3 sky_hor;
global uniform vec3 sky_top;
global uniform float district_glow;
uniform float travel_m = 0.0;
// 0 when the pod stands or creeps, 1 from about 120 km/h. Stops the single seam ahead of a
// parked pod from reading as a stray line across the road (on the grid and after a stop).
uniform float seam_amount = 1.0;
// Lateral offset, longitudinal station, heading relative to road (radians), intensity.
uniform vec4 pod_light = vec4(0.0);
uniform float surface_gain : hint_range(0.0,1.0) = 1.0;

// Half-width in metres. Average a narrow rectangular seam over a box shutter.
// The circular distance is continuous at the UV wrap, unlike fract derivatives.
float seam_box(float d, float half_w, float span) {
    float a = max(span * 0.5, 0.001);
    float covered = max(0.0, min(d + a, half_w) - max(d - a, -half_w));
    return covered / (2.0 * a);
}

float line_mask(float d, float w) {
	float fw = fwidth(d) + 0.0001;
	return 1.0 - smoothstep(w - fw, w + fw, abs(d));
}

void vertex() {
	edge_col = mix(COLOR.rgb, vec3(1.0, 0.55, 0.12), final_mix);
}

void fragment() {
	float x = UV.x;
	float s = UV.y;
	vec3 col = base_color;
	// Transverse seams every 12 m give a strong sense of speed close to the camera.
	float pixel_s = fwidth(s);
    float pixel_x = fwidth(x);
    float span = max(pixel_s, travel_m);
    float d_m = (fract(s / seam_spacing + 0.5) - 0.5) * seam_spacing;
    float near_mask = 1.0 - smoothstep(0.8, 3.2, pixel_s);
    float seam = seam_box(d_m, 0.09, span) * near_mask * seam_amount;
	col = mix(col, seam_color, seam * 0.8);
	// Panel stripe texture along the length.
	float panel = smoothstep(-0.2,0.2,cos(x*1.1424));
	col *= mix(0.92, 1.05, panel);
	// Centre dashes.
	float dash = line_mask(x, 0.12) * step(0.55, fract(s / 18.0));
	col = mix(col, vec3(0.55, 0.58, 0.62), dash * 0.6);
	// Edge lines (R03-B): the outer emitter sits on the collision limit, the inner marking runs
	// parallel 0.5 m inboard. Double line so the edge reads without colour.
	float edge = line_mask(abs(x) - (half_width - 0.16), 0.16) + line_mask(abs(x) - (half_width - 0.62), 0.06);
	// Start / finish chequer.
	float chk = 0.0;
	float df = s - finish_s;
	// Box-filtered over the pixel footprint, with soft band edges: the old hard-edged squares
	// shimmered into a flickering line ahead of the grid at a grazing view.
	float band_s = min(abs(s), abs(df));
	float band = clamp((3.0 - band_s) / max(pixel_s, 0.001) + 0.5, 0.0, 1.0);
	if (band > 0.0) {
		vec2 p = vec2(x, s) / 1.5;
		vec2 w = max(vec2(pixel_x, pixel_s) / 1.5, vec2(0.0001));
		vec2 i = 2.0 * (abs(fract((p - 0.5 * w) * 0.5) - 0.5) - abs(fract((p + 0.5 * w) * 0.5) - 0.5)) / w;
		chk = 0.5 - 0.5 * i.x * i.y;
		col = mix(col, mix(vec3(0.05), vec3(0.85), chk), band);
	}
	// R01 deck: small amber marker lights on both shoulders at every panel joint.
	float joint = fract(s / seam_spacing + 0.5) - 0.5;
	float lamp = line_mask(joint, 0.35 / seam_spacing) * line_mask(abs(x) - (half_width - 1.05), 0.12);
	// Cheap satin reflection based on the same palette as scenery. Keep it
    // detached from the boost-pad and guidance colours.
    vec3 n_world = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
    vec3 ray = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
    float sky_mix = smoothstep(-0.10, 0.65, reflect(ray, n_world).y);
    float fres = pow(1.0 - clamp(abs(dot(ray,n_world)),0.0,1.0), 3.0);
    vec3 tint = mix(sky_hor, sky_top, sky_mix);
    float side = abs(x) / half_width;
    float shoulder = smoothstep(0.64,0.72,side) * (1.0-smoothstep(0.90,0.94,side));
    float rib = seam_box((fract(s / 3.0 + 0.5) - 0.5)*3.0, 0.32, span);
    float ridges = cos(x*17.0 + 0.13*sin(s*0.5)) * (1.0-smoothstep(0.06,0.19,pixel_x));
    float rail = line_mask(abs(x)-half_width*0.68,0.04);
    float detail = near_mask * (shoulder*(0.30 + 0.60*rib + 0.14*ridges) + 0.45*rail);
    float wash = 0.5 + 0.5*cos(0.137*s + 0.94*x);
    float warm = wash*wash * smoothstep(0.32,0.95,side) * clamp(district_glow,0.0,1.0);
    vec3 bounce = (vec3(0.017,0.022,0.039) + tint * (0.025+0.07*fres)) * (0.85 + detail + panel*0.12 - 0.48*seam);
    bounce += warm * vec3(0.045,0.019,0.007);
    bounce *= surface_gain * smoothstep(0.0, 0.09, n_world.y * 0.05 + 0.10);
    // Two warm pools tied to the yaw of the vehicle. Only shade its immediate footprint.
    float ds = s - pod_light.y;
    if (abs(ds) < 10.0 && pod_light.w > 0.0) {
        float sn = sin(pod_light.z);
        float cs = cos(pod_light.z);
        float dx = x - pod_light.x;
        vec2 jet = vec2((abs(cs*dx-sn*ds)-0.84)/0.58, (sn*dx+cs*ds+2.6)/1.9);
        bounce += vec3(0.32,0.115,0.024)*pod_light.w*exp2(-dot(jet,jet))*surface_gain;
    }
    ALBEDO = col;
	ROUGHNESS = mix(0.78, 0.6, seam);
	METALLIC = 0.0;
	SPECULAR = 0.3;
	EMISSION = bounce + edge_col * clamp(edge, 0.0, 1.0) * edge_glow + vec3(1.0, 0.6, 0.2) * lamp * 1.6;
}
