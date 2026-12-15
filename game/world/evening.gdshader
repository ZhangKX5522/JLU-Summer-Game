shader_type sky;
#include "res://world/horizon.gdshaderinc"
uniform vec4 flight_horizon = vec4(0.);
float star_hash(vec2 p){
 vec3 v=fract(p.xyx*vec3(.106,.117,.088));
 v+=dot(v,v.zxy+32.23);
 return fract((v.x+v.y)*v.z);
}
void sky(){
 vec3 r=EYEDIR;
 vec3 s=normalize(campus_sun.xyz);
 float d=length(r-s);
 vec3 radiance=evening(r,0.);
 if(!AT_CUBEMAP_PASS){
  float solar=1.-smoothstep(.010,.012,d);
  radiance+=mix(vec3(1.,.74,.38),vec3(1.,.96,.88),campus_sky.x)*(solar*12.+.81*exp(-45.*d))*campus_sun.w;
  if(campus_air.z>.0){
   float m=length(r+s);
   vec2 skygrid=r.xz*256./(r.y+1.2);
   float cell=star_hash(floor(skygrid));
   float star=smoothstep(.993,1.,cell)*(1.-smoothstep(.0,.26,length(fract(skygrid)-.5)));
   vec3 moon=vec3(.82,.92,1.)*(.066*exp(-m*6.)+.27*exp(-m*49.)+2.6*(1.-smoothstep(.012,.014,m)));
   radiance+=(moon+vec3(.53,.63,.79)*star*smoothstep(.04,.38,r.y))*campus_air.z*(1.-campus_sky.w);
  }
  // At altitude the far clip lies below the horizon. Carry the same
  // illuminated fog there instead of the dark ground of the sky probe.
  float rim=flight_horizon.w*(1.-smoothstep(-.055,.123,r.y));
  radiance=mix(radiance,flight_horizon.rgb,rim);
 }
 COLOR=radiance;
}
