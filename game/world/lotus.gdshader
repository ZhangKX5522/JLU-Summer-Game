shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap;
global uniform vec4 campus_season;
global uniform vec4 campus_air;
varying flat float part;
varying float variation;
void vertex(){
 part=UV2.x;
 vec2 p=MODEL_MATRIX[3].xz;
 variation=fract(29.*sin(p.x*6.18+p.y));
 float volume=smoothstep(.04,.89,campus_season.y+(.35+variation*.28)*campus_season.z);
 VERTEX*=volume;
 VERTEX.y-=.14*(1.-volume);
 VERTEX.y+=sin(TIME*1.7+p.x*2.+p.y)*.009;
 VERTEX.x+=sin(p.y+TIME*2.)*VERTEX.y*(.062+.065*campus_air.w);
}
void fragment(){
 if(!FRONT_FACING)NORMAL=-NORMAL;
 bool petal=part>1.5 && part<3.5;
 float vein=pow(abs(cos(UV.x*(petal?11.:18.)*PI)),21.);
 vec3 leaf=mix(vec3(.018,.098,.047),vec3(.106,.294,.071),variation);
 vec3 bloom=mix(vec3(.97,.611,.563),vec3(.832,.064,.185),UV.y*UV.y);
 bloom=mix(bloom,vec3(.935,.39,.021),1.-smoothstep(.0,.19,UV.y));
 ALBEDO=(petal?bloom:leaf)*(.73+.32*UV.y+.19*vein);
 ALBEDO=mix(ALBEDO,vec3(.241,.139,.036),campus_season.z*.86);
 BACKLIGHT=ALBEDO*(petal?.56:.16);
 ROUGHNESS=.49-.23*campus_air.x;
}
