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
 // Spent flowers leave ochre stems and pads in autumn.
 if(part>1.5 && part<3.5)volume*=1.-smoothstep(.01,.68,campus_season.z);
 volume*=1.-smoothstep(34.,47.,distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,MODEL_MATRIX[3].xyz));
 VERTEX*=volume;
 VERTEX.y-=.14*(1.-volume);
 VERTEX.y+=sin(TIME*1.7+p.x*2.+p.y)*.009;
 VERTEX.x+=sin(p.y+TIME*2.)*VERTEX.y*(.062+.065*campus_air.w);
}
void fragment(){
 if(dot(VIEW,NORMAL)<0.)NORMAL=-NORMAL;
 bool petal=part>1.5 && part<3.5;
 float vein=pow(abs(cos((UV.x+(petal?0.:.008*sin(UV.y*14.+variation)))*(petal?11.:18.)*PI)),21.);
 float ridges=sin(UV.x*96.+UV.y*4.)*.036+sin(31.*UV.y+.34*sin(UV.x*21.))*.021;
 NORMAL=normalize(NORMAL+vec3(ridges,vein*.096,.0));
 vec3 leaf=mix(vec3(.018,.098,.047),vec3(.106,.294,.071),variation);
 vec3 bloom=mix(vec3(.792,.411,.343),vec3(.672,.038,.15),UV.y*UV.y);
 bloom=mix(bloom,vec3(.935,.39,.021),1.-smoothstep(.0,.19,UV.y));
 ALBEDO=(petal?bloom:leaf)*(.61+.35*UV.y+.19*vein+ridges);
 ALBEDO=mix(ALBEDO,vec3(.241,.139,.036),campus_season.z*.86);
 BACKLIGHT=ALBEDO*(petal?.31:.095);
 ROUGHNESS=.49-.23*campus_air.x;
}
