shader_type canvas_item;
render_mode unshaded;
// Peripheral speed cue. Uses the projected course and pod, never a world-space horizon.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 focus = vec2(0.5,0.45);
uniform vec2 pod_uv = vec2(0.5,0.64);
uniform float strength = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 d = uv - focus;
	float edge = smoothstep(0.23,0.78,length(d*aspect));
	float keep_out = smoothstep(0.0,0.24, length((uv-pod_uv)*aspect)-0.25);
	float m = strength * edge * keep_out;
	vec3 c = textureLod(screen_tex,uv,0.0).rgb;
	if (m > 0.005) {
		vec2 trail = d * (0.065*m);
		float w = 1.0;
		for(int i=1;i<6;i++) {
			float t = float(i)*0.20;
			vec2 tap = uv - trail*t;
			float a = (1.0-0.58*t)*smoothstep(0.21,0.30,length((tap-pod_uv)*aspect));
			c += textureLod(screen_tex,tap,0.0).rgb*a;
			w += a;
		}
		c /= w;
	}
	COLOR = vec4(c,1.0);
}
