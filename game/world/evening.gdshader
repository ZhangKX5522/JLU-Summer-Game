shader_type sky;
#include "res://world/horizon.gdshaderinc"
void sky(){
 vec3 r=EYEDIR;
 float d=length(r-normalize(sunshine));
 vec3 radiance=evening(r,0.);
 float solar=1.-smoothstep(.014,.016,d);
 if(!AT_CUBEMAP_PASS){
  radiance+=vec3(1.,.838,.424)*(solar*12.+.81*exp(-45.*d));
 }
 COLOR=radiance;
}
