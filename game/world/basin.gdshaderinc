#include "res://world/horizon.gdshaderinc"
#include "res://world/weathering.gdshaderinc"
varying vec3 loc;
// The two closest distorted cells yield tapered fracture lines. The same
// fracture field crosses the lip of the spill and the lake without a seam.
float fissure(vec2 p){
 vec2 base=floor(p);
 vec2 f=fract(p);
 vec2 best=vec2(10.);
 for(int i=-1;i<=1;i++){
  for(int j=-1;j<=1;j++){
   vec2 g=vec2(float(i),float(j));
   vec2 seed=vec2(salt20(g+base),salt20(g+base+177.68));
   vec2 delta=g+.15+.7*seed-f;
   float d=dot(delta,delta);
   best=vec2(min(best.x,d),min(best.y,max(best.x,d)));
  }
 }
 float line=best.y-best.x;
 return 1.-smoothstep(.002,.009+.46*fwidth(line),line);
}
uniform float bounce=1.;
uniform sampler2D banks:source_color,filter_linear_mipmap,repeat_disable;
// Reproject each reflected ray to a horizontal shoreline ellipse. The
// captured tree line stays attached to the bank even at grazing angles.
vec3 sample_face(float side,float row,vec2 uv){
 vec2 coord=(vec2(side,row)+clamp(uv*.5+.5,vec2(.009),vec2(.991)))/vec2(4.,3.);
 return textureLod(banks,coord,1.4).rgb;
}
vec3 shoreline(vec3 ray,vec3 fallback,float row){
 bool yan=row==2.;
 vec2 origin=mix(vec2(69.,-715.),vec2(84.,-599.),row);
 vec2 radii=mix(vec2(65.,69.),vec2(53.,29.),row);
 // Yan Lake shares Mayflower's rotated axes. Intersect in that frame,
 // then sample sky directions in the original world orientation.
 mat2 basis=mat2(1.);
 if(yan){
  origin=vec2(-1365.8,-1070.9);
  radii=vec2(74.,49.);
  basis=mat2(vec2(-.8364,-.5481),vec2(-.5481,.8364));
 }
 vec2 dp=(basis*(loc.xz-origin))/radii;
 vec2 dr=(basis*ray.xz)/radii;
 float a=max(dot(dr,dr),.000001);
 float b=dot(dr,dp);
 float t=(sqrt(max(.00001,b*b-a*(dot(dp,dp)-1.)))-b)/a;
 vec3 v=normalize(loc+max(3.,t)*ray-vec3(origin.x,row==1.?1.47:.65,origin.y));
 if(abs(v.y)>.46)return fallback;
 // Interpolate across face borders without sampling an unrelated atlas tile.
 float blend=smoothstep(-.042,.042,abs(v.x)-abs(v.z));
 vec3 tree=vec3(0.);
 if(blend<1.)tree=(1.-blend)*sample_face(v.z>0.?0.:2.,row,vec2(-v.x/v.z,-v.y/abs(v.z)));
 if(blend>0.)tree+=blend*sample_face(v.x>0.?1.:3.,row,vec2(v.z/v.x,-v.y/abs(v.x)));
 float fade=(1.-smoothstep(.165,.46,abs(v.y)))*(1.-smoothstep(1.12,1.34,length(dp)));
 return mix(fallback,adapt_probe(tree)*vec3(.82,.87,.94),fade*bounce);
}
vec3 bank(vec3 ray,vec3 fallback){
 if(loc.x< -1200.)return shoreline(ray,fallback,2.);
 float reach=smoothstep(-653.,-643.,loc.z);
 if(reach<=0.)return shoreline(ray,fallback,0.);
 if(reach>=1.)return shoreline(ray,fallback,1.);
 return mix(shoreline(ray,fallback,0.),shoreline(ray,fallback,1.),reach);
}
float rip(vec2 p,float t){
 return sin(dot(p,vec2(.43,1.42))+t*1.27+.63*sin(p.x*.89+t))*.31+
 sin(dot(p,vec2(.82,2.21))-t*1.93+.91*sin(p.x+p.y+t))*.28+
 sin(dot(p,vec2(2.44,-3.01))+t*1.37+sin(p.y*2.+t))*.21+
 sin(dot(p,vec2(4.21,5.49))+t*1.83+sin(p.x*2.43+t*2.))*.12;
}

void sample_lake(vec3 eye,mat4 view_mat,out vec3 ALBEDO_result,out vec3 EMISSION_result,out vec3 NORMAL_result,out float ROUGHNESS_result){
 vec3 v=loc-eye;
 float dist=length(v);
 vec3 wo=v/dist;
 vec2 w=loc.xz;
 vec3 s=normalize(campus_sun.xyz);
 vec2 drift=vec2(.23,.166)*TIME;
 float current=.79+.21*cos(w.x*.29+sin(w.y*.34)+TIME*.4);
 vec2 swell=vec2(rip(w.yx*1.13,TIME*.74),rip(w*1.61,TIME*.71));
 vec2 rough=vec2(rip(w*6.13+drift,TIME*.89),rip(w.yx*5.37-drift,TIME*1.19));
 // Short chop fades under calm conditions. Independent ripples break up
 // the reflection without erasing the silhouette of the bank.
 float wind=.372+.52*campus_air.w+.223*campus_air.x;
 vec2 slant=(swell*.056+rough*mix(.044,.018,smoothstep(6.,49.,dist)))*current*wind;
 float cold=campus_season.w;
 vec2 taps=vec2(0.);
 if(campus_air.x>0. && dist<36.)taps=rings20(w*2.81,TIME);
 slant+=campus_air.x*taps*.21*(1.-smoothstep(8.,36.,dist));
 slant*=1.-cold;
 float grain=fleck20(w*2.4);
 slant+=cold*.031*(vec2(grain,fleck20(w*3.26))-.5);
 vec3 n=normalize(vec3(slant.x,1.,slant.y));
 vec3 r=reflect(wo,n);
 float fres=pow(clamp(1.-dot(-wo,n),0.,1.),4.);
 // A slightly directional lobe elongates glints along the setting sun.
 vec3 halfway=normalize(s-wo);
 vec2 tangent=vec2(-s.z,s.x);
 vec2 delta=halfway.xz-n.xz;
 float width=dot(delta,tangent);
 float along=dot(delta,s.xz);
 float spark=exp(-2860.*width*width-886.*along*along);
 float broad=exp(-95.*width*width-31.*along*along);
 vec3 sky=evening(r,mix(1.4,3.6,smoothstep(6.,75.,dist)));
 if(r.y<.55)sky=bank(r,sky);
 float scatter=.5+.5*sin(w.y*.106+sin(w.x*.14));
 ALBEDO_result=mix(vec3(.018,.053,.061),vec3(.021,.082,.058),scatter);
 // A slight amber shift where the far bank blends into the water.
 ALBEDO_result*=cloud_light(loc)*(vec3(1.)+campus_season.z*vec3(.31,-.18,-.18));
 ROUGHNESS_result=.241+.088*scatter;

 NORMAL_result=normalize((view_mat*vec4(n,0.)).xyz);
 EMISSION_result=sky*vec3(.76,.92,1.)*(.107+.437*fres)+mix(vec3(1.,.62,.258),vec3(1.,.944,.811),campus_sky.x)*campus_sun.w*(spark*3.6+broad*.32);
 if(cold>.001){
  float frost=fleck20(w*.13+grain*.05);
  float layer=fleck20(w*.67+.16*frost);
  float cover=smoothstep(.49,.77,.66*frost+.27*layer+.14*grain+.19*campus_air.y);
  float crack=0.;
  if(dist<49.){
   crack=fissure(w*.314+.018*grain+.028*layer)*smoothstep(.27,.71,layer)*(1.-smoothstep(18.,49.,dist));
  }
  vec3 ice=mix(vec3(.079,.177,.211),vec3(.253,.411,.495),frost);
  ice+=vec3(.36,.44,.49)*(.13*grain+.66*crack);
  ice=mix(ice,powder20(w,grain),cover);
  ALBEDO_result=mix(ALBEDO_result,ice,cold);
  ROUGHNESS_result=mix(ROUGHNESS_result,.29+.49*cover,cold);
  EMISSION_result=mix(EMISSION_result,sky*vec3(.65,.85,1.)*(.052+.21*fres)*(1.-.92*cover),cold);
 }
}
