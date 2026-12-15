shader_type spatial;
global uniform vec4 campus_season;
global uniform vec4 campus_air;
render_mode cull_disabled,diffuse_lambert_wrap,specular_disabled;
uniform sampler2D survey:filter_linear,repeat_disable;
uniform float pitch;
uniform float reach;
varying vec3 ink;
varying float translucency;
float hash(vec2 p) {
 vec3 a=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
 a+=dot(a,a.yzx+19.19);return fract((a.x+a.y)*a.z);
}
#include "res://world/grade.gdshaderinc"
void vertex(){
 vec2 base=MODEL_MATRIX[3].xz;
 vec2 cell=round(base/pitch);
 float r=hash(cell);
 float t=hash(cell+53.);
 vec2 jitter=(vec2(r,t)-.5)*pitch*.82;
 vec2 root=cell*pitch+jitter;
 float d=distance(root,CAMERA_POSITION_WORLD.xz);
 vec4 loc=textureLod(survey,(vec2(root.x,-root.y)+vec2(1792.5,256.5))/vec2(3072,2048),0.);
 // Narrow plantings by the main entrance are smaller than the survey cells.
 vec2 plaza=abs(root);
 bool bed=(plaza.x<13.68 && abs(root.y+64.)<34.66) || (plaza.x<13.38 && min(abs(root.y+121.),abs(root.y+146.))<4.88);
 bool verge=abs(plaza.x-23.533)<.325 && abs(root.y+60.8)<37.87;
 if(bed || verge)loc.b=.92;
 float density=smoothstep(.28,.92,loc.b)*(1.-smoothstep(reach*.64,reach,d));
 // The two outer grids use single triangles. Keep the wide blades away
 // from the eye and narrow each ring before it disappears.
 if(pitch>.7)density*=smoothstep(8.,14.,d);
 else if(pitch>.3)density*=smoothstep(2.5,6.8,d);
 // In winter only dried stems poke through the deeper drifts.
 density*=1.-smoothstep(26.,61.,CAMERA_POSITION_WORLD.y);
 density*=1.-campus_season.w*(1.-.43*smoothstep(.89,.992,COLOR.r));
 if(density<.003){
  VERTEX=vec3(0.);
  ink=vec3(0.);
  translucency=0.;
  NORMAL=vec3(0.,1.,0.);
 }else{
  float gust=sin(dot(root,vec2(.74,.31))+TIME*1.14+sin(root.y*.717-TIME*.61));
  float wave=.69*gust+.36*sin(dot(root,vec2(2.42,-.817))+TIME*2.4+2.*COLOR.r);
  float meadow=sin(root.x*.532+sin(root.y*.4)*1.7)+cos(root.y*.94+cos(root.x*.62));
  float hue=clamp(.08+COLOR.r*.38+t*.22+.097*meadow,0.,1.);
  float seed=step(.949,COLOR.r)*step(.69,t);
  vec3 a=VERTEX;
  float f=COLOR.g;
  float angle=TAU*hash(cell+412.);
  mat2 rotation=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
  a.xz=rotation*a.xz*sqrt(density);
  a.y*=density*(.81+t*.31+.136*meadow+.29*seed);
  // Keep the two open lawns near the willows closely mown.
  float mown=(1.-smoothstep(131.,139.,abs(root.x-4.)))*(1.-smoothstep(51.,55.,abs(root.y+380.)));
  a.y*=1.-.58*mown;
  // Shorter, tended grass at the planted edges of the two Nanyuan walks.
  vec2 dorm=root-vec2(-256.6,-941.);
  float along=dot(dorm,vec2(.217,-.97617));
  float across=dot(dorm,vec2(.97617,.217))+4.;
  float garden=(1.-smoothstep(19.,24.,abs(across)))*smoothstep(10.,20.,along)*(1.-smoothstep(200.,210.,along));
  a.y*=1.-.56*garden;
  // The grass under the residence 7 rack is worn by parked wheels.
  vec2 rack=root-vec2(-56.1384,-993.1094);
  float tread=length(rack-vec2(.93853,.34517)*clamp(dot(rack,vec2(.93853,.34517)),-3.91,3.91));
  a.y*=.37+.63*smoothstep(.62,1.53,tread);
  a.y*=1.-.39*campus_season.x;
  a.xz+=vec2(.056,-.032)*f*f*(wave*(.75+campus_air.w*1.38)+.27)*density;
  // Sample the foot of each blade on slopes rather than a single point
  // at the centre of a half-metre-wide tuft.
  vec2 foot=root+a.xz*(1.-.29*f);
  vec2 ground=textureLod(survey,(vec2(foot.x,-foot.y)+vec2(1792.5,256.5))/vec2(3072,2048),0.).rg;
  a.y+=ground.r*2.55+(ground.g*255.-23.)*.0025-.025;
  if(bed || verge){
   a.y=(a.y-ground.r*2.55-(ground.g*255.-23.)*.0025)*(verge?.67:.52)
       +(verge?-.053:(root.y< -110.?.262:.237));
   a.xz*=.87;
  }
  a.y+=datum(foot);
  a.xz+=root-base;
  VERTEX=a;
  NORMAL=normalize(vec3((r-.5)*.84+.26*wave*f,1.,(t-.5)*.74+(COLOR.r-.5)*.48));
  ink=mix(vec3(.019,.057,.014),vec3(.225,.355,.050),hue)*(.47+f*1.12);
  ink=mix(ink,vec3(.43,.325,.103),seed*f*f);
  ink*=1.+campus_season.z*vec3(.79,-.154,-.31)+campus_season.x*vec3(.06,.095,.015);
  vec3 straw=mix(vec3(.18,.113,.044),vec3(.652,.472,.26),f);
  ink=mix(ink,straw,campus_season.w)*(1.-campus_air.x*.24);
  float toward=textureLod(survey,(vec2(root.x,-root.y)+vec2(1793.32,255.977))/vec2(3072,2048),0.).r;
  ink*=clamp(.995+(loc.r-toward)*3.61,.64,1.23);
  translucency=.13+f*f*(.61+.19*COLOR.b);
 }
}
void fragment(){
 ALBEDO=ink;
 ROUGHNESS=.88-.24*campus_air.x;
 BACKLIGHT=ink*vec3(1.24,1.,.47)*translucency;
}
