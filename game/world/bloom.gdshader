shader_type spatial;
global uniform vec4 campus_season;
global uniform vec4 campus_air;
render_mode cull_disabled,diffuse_lambert_wrap,specular_disabled;
uniform sampler2D survey:filter_linear,repeat_disable;
uniform sampler2D flower:source_color,filter_linear_mipmap,repeat_disable;
uniform float pitch;
uniform float reach;
varying vec3 dye;
float seed_at(vec2 cell){
 vec3 p=fract(vec3(cell.xyx)*vec3(.1337,.1734,.1821));
 p+=dot(p,p.zyx+17.31);
 return fract((p.x+p.z)*p.y);
}
#include "res://world/grade.gdshaderinc"
void vertex(){
 vec2 base=MODEL_MATRIX[3].xz;
 vec2 cell=round(base/pitch);
 float seed=seed_at(cell);
 float r=seed_at(cell+34.);
 vec2 root=cell*pitch+(vec2(r,seed)-.5)*pitch*.95;
 vec4 soil=textureLod(survey,(vec2(root.x,-root.y)+vec2(1792.5,256.5))/vec2(3072.,2048.),0.);
 float group=sin(root.x*1.28+cos(root.y*1.73))+cos(root.y*.89+.72*sin(root.x*.85));
 float mixin=smoothstep(.94,1.64,group+seed*.67);
 float visible=mixin*smoothstep(.84,.99,soil.b)*smoothstep(.018,.091,soil.r)*(1.-smoothstep(reach*.56,reach,distance(root,CAMERA_POSITION_WORLD.xz)));
 if(abs(root.x-4.)<137. && abs(root.y+380.)<55.)visible*=.28;
 visible*=(1.-campus_season.w-.61*campus_season.z)*(1.-smoothstep(26.,61.,CAMERA_POSITION_WORLD.y));
 if(visible<.006){
  VERTEX=vec3(0.);
  NORMAL=vec3(0.,1.,0.);
  dye=vec3(0.);
 }else{
  float theta=seed_at(cell-87.)*TAU;
  mat2 rotation=mat2(vec2(cos(theta),sin(theta)),vec2(-sin(theta),cos(theta)));
  VERTEX.xz=rotation*VERTEX.xz;
  NORMAL.xz=rotation*NORMAL.xz;
  float sway=sin(dot(root,vec2(.74,.31))+TIME*1.14+sin(root.y*.717-TIME*.61));
  VERTEX.xz+=vec2(.15,-.086)*(sway*(.58+.88*campus_air.w)+.27)*VERTEX.y;
  VERTEX*=visible*(.74+.41*r);
  VERTEX.xz+=root-base;
  VERTEX.y+=datum(root)+soil.r*2.55+(soil.g*255.-23.)*.0025-.022;
  dye=mix(vec3(.99,.871,.632),vec3(.934,.469,.068),step(.66,seed_at(floor(root*.63))));
  dye=mix(dye,vec3(.98,.57,.72),campus_season.x*.82);
 }
}
void fragment(){
 if(UV.x<-.01){
  ALBEDO=vec3(.083,.158,.014);
  ALPHA=1.;
 }else{
  vec4 petal=texture(flower,UV,-.24);
  ALBEDO=petal.rgb*mix(vec3(1.),dye,smoothstep(.10,.21,length(UV-.5)));
  ALPHA=petal.a;
  BACKLIGHT=ALBEDO*vec3(.62,.49,.23);
 }
 ALPHA_SCISSOR_THRESHOLD=.45;
 ROUGHNESS=.915-.22*campus_air.x;
}
