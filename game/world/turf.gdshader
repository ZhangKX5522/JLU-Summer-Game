shader_type spatial;
global uniform vec4 campus_season;
global uniform vec4 campus_air;
#include "res://world/clouds.gdshaderinc"
render_mode cull_disabled,diffuse_lambert_wrap,specular_disabled;
uniform sampler2D t_grass:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D survey:filter_linear,repeat_disable;
uniform sampler2D crown:filter_linear_mipmap,repeat_disable;
varying vec2 w;
float h(vec2 p){
 vec3 p3=fract(vec3(p.xyx)*.1031); p3+=dot(p3,p3.yzx+33.33);return fract((p3.x+p3.y)*p3.z);
}
float noise2(vec2 p){
 vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);
}
vec2 campus(vec2 p){return (vec2(p.x,-p.y)+vec2(1792.5,256.5))/vec2(3072,2048);}
float ground(vec2 p){
 vec4 a=textureLod(survey,campus(p),0.);
 return a.r*2.55+(a.g*255.-23.)*.0025-.006;
}
#include "res://world/grade.gdshaderinc"
#include "res://world/weathering.gdshaderinc"
void vertex(){
  vec2 g=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
  float d=distance(vec3(g.x,0.,g.y),CAMERA_POSITION_WORLD);
  vec2 dd=vec2(1.,0.);
  float y=ground(g);
  VERTEX.y=mix(y,-.41,smoothstep(227.,298.,d));
  // The hidden part of each tile is below the flat terrain and roads.
  if(textureLod(survey,campus(g),0.).r<.001)VERTEX.y=-.115;
  VERTEX.y+=datum(g);
  NORMAL=normalize(vec3(ground(g-dd)-ground(g+dd),2.,ground(g-dd.yx)-ground(g+dd.yx)));
  w=g;
}
void fragment(){
 vec3 leaf=texture(t_grass,w*.333).rgb;
 vec3 crosslay=texture(t_grass,w.yx*.076).rgb;
 float patchy=.62*noise2(w*.061)+.38*noise2(.31*w);
 float herbs=noise2(w*.77+.63*noise2(w*.17));
 vec3 dye=mix(vec3(.028,.105,.019),vec3(.177,.294,.056),smoothstep(.122,.895,patchy));
 vec3 field=(.66+.18*herbs)*dye+(leaf*.79+crosslay*.42)*vec3(.212,.346,.18);
 float occlusion=texture(crown,campus(w)).r;
 float stubble=smoothstep(.22,.67,leaf.g*.93+herbs*.26);
 ALBEDO=field*(.644+.262*stubble+.22*herbs)*(1.-.72*occlusion);
 ALBEDO*=1.+campus_season.z*vec3(.71,-.17,-.36)+campus_season.x*vec3(.07,.07,-.12);
 ALBEDO*=(1.-campus_local.x*.27)*cloud_light(vec3(w.x,0.,w.y));
 if(campus_season.w>.001){
  float shallow=clamp(occlusion*.46+.34*herbs+.2*patchy,0.,1.);
  vec3 snow=powder20(w,herbs)*(1.-.29*occlusion);
  float cover=smoothstep(.04+.18*shallow,.87+.12*shallow,campus_season.w);
  ALBEDO=mix(ALBEDO,snow,cover);
 }
 ROUGHNESS=.924-.22*campus_air.x;
}
