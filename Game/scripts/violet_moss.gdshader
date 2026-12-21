shader_type spatial;
render_mode shadows_disabled;

// A single mesh follows the near P02 fin. Each pad carries the point it was
// grown on (UV.xy, UV2.x), its rock normal (COLOR) and its colony ID (UV2.y).
global uniform vec3 sun_dir;
global uniform float cloud_y;
global uniform vec3 cloud_color;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 world_p;
varying float tip;
varying float tint;

void vertex() {
    vec3 anchor = vec3(UV, UV2.x);
    vec3 base = (MODEL_MATRIX * vec4(anchor, 1.0)).xyz;
    vec3 axis = normalize(COLOR.rgb * 2.0 - 1.0);
    vec3 facing = normalize(mat3(MODEL_MATRIX) * axis);
    float shade = 1.0 - smoothstep(-0.25, 0.02, dot(facing, normalize(sun_dir)));
    float id = floor(UV2.y + 0.04);
    // Keep different islands on adjacent rocks. Selection stays fixed as the camera moves.
    float seed = dot(MODEL_MATRIX[3].xz, vec2(0.031, 0.017)) + id * 0.75488;
    float pick = fract(seed);
    float h = base.y - cloud_y;
    float grow = shade * smoothstep(25.0, 49.0, h) * (1.0 - smoothstep(151.0, 207.0, h));
    grow *= smoothstep(0.29, 0.42, pick) * (1.0 - smoothstep(104.0, 185.0, distance(CAMERA_POSITION_WORLD, base)));
    // Retract into the attachment point before the lower-detail rock takes over.
    VERTEX = mix(anchor - axis * 0.65, VERTEX, grow);
    world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    tip = clamp((UV2.y - id) * 2.5, 0.0, 1.0);
    tint = pick;
}

void fragment() {
    float grain = texture(noise_tex, world_p.xy * 0.58 + world_p.z * vec2(0.41, -0.23)).r;
    float soft = smoothstep(0.02, 1.12, tip + (grain - 0.5) * 1.05);
    vec3 velvet = mix(vec3(0.047,0.006,0.095), vec3(0.44,0.073,0.89), soft);
    velvet *= 0.42 + 0.30 * tint + 0.48 * grain;
    velvet += vec3(0.21, 0.095, 0.23) * smoothstep(0.58, 0.82, grain) * tip;
    float air = smoothstep(2.0, 68.0, world_p.y - cloud_y);
    ALBEDO = mix(cloud_color, velvet, air);
    SPECULAR = 0.13;
    ROUGHNESS = 0.97;
}
