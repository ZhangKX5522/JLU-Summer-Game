shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform vec4 campus_season;
global uniform vec4 campus_air;
varying vec3 point;
varying vec3 normal_world;

void vertex() {
    point = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
    normal_world = MODEL_NORMAL_MATRIX * NORMAL;
}

float grain(vec3 p) {
    vec3 q = fract(p * vec3(.1091, .1739, .1317));
    q += dot(q, q.yzx + 31.71);
    return fract((q.x + q.y) * q.z);
}

void fragment() {
    if (!FRONT_FACING) NORMAL = -NORMAL;
    vec3 n = normalize(normal_world);
    // Filter the grit out as the metal and mortar approach pixel size.
    float crisp = 1. - smoothstep(.001, .014, length(fwidth(point)));
    float fleck = (grain(floor(point * 285.)) - .5) * crisp;
    vec3 tint = pow(COLOR.rgb, vec3(2.2));
    float cover = campus_season.w * smoothstep(.53, .93, n.y);
    float wet = campus_air.x * (.47 + .49 * max(n.y, 0.));
    ALBEDO = mix(tint * (1. + .18 * fleck - .22 * wet), vec3(.72, .80, .90), cover);
    METALLIC = min(UV.y, .76) * (1. - cover);
    ROUGHNESS = mix(max(.12, UV.x + .12 * fleck - .24 * wet), .83, cover);
    if (UV.y > 1.) {
        METALLIC = .02;
        EMISSION = vec3(1., .55, .21) * (3.3 + .52 * max(n.y, 0.)) * campus_air.z;
    }
}
