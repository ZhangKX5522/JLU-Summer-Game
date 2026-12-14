shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 world_point;
varying vec3 world_normal;
void vertex(){
    world_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    world_normal=MODEL_NORMAL_MATRIX*NORMAL;
}
float hash(vec2 point){
    vec3 p=fract(point.xyx*.1031);
    p+=dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}
global uniform vec4 campus_season;
global uniform vec4 campus_air;
void fragment(){
    vec3 base=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
    vec3 n=normalize(world_normal);
    vec2 p=abs(n.y)>.71?world_point.xz:vec2(dot(world_point.xz,normalize(n.zx*vec2(1.,-1.)+.00001)),world_point.y);
    // Satin mill lines on aluminium, short stipple in honed granite.
    float metal=smoothstep(.19,.48,UV.y);
    float near_weight=1.-smoothstep(.001,.012,length(fwidth(p)));
    vec2 grid=p*mix(vec2(260.),vec2(6.4,320.),metal);
    float grain=(hash(floor(grid))-.5)*near_weight;
    ALBEDO=base*(1.+grain*.16)*(.7+.3*smoothstep(.1,.53,world_point.y));
    ROUGHNESS=UV.x+grain*.119;
    METALLIC=min(UV.y,.84);
    if(UV.y>1.0){
        METALLIC=.03;
        EMISSION=base*(UV.y-1.)*(.29+campus_air.z*1.43);
    }

 float coat=campus_season.w*smoothstep(.29,.82,n.y)*(.86+.13*(grain+.5));
 float wetness=campus_air.x*(1.-coat);
 ALBEDO=mix(ALBEDO*(1.-.28*wetness),vec3(.68,.758,.842),coat);
 ROUGHNESS=mix(ROUGHNESS*(1.-.47*wetness),.82,coat);
}
