// Exposed horizontal surfaces hold powder and scattered wet patches.
// World coordinates keep the grain registered when crossing tile boundaries.
float salt20(vec2 p){
 vec3 k=fract(vec3(p.xyx)*vec3(.097,.107,.111));
 k+=dot(k,k.zyx+28.8);
 return fract((k.x+k.y)*k.z);
}
float fleck20(vec2 p){
 vec2 a=floor(p),b=fract(p);
 b=b*b*(3.-2.*b);
 return mix(mix(salt20(a),salt20(a+vec2(1,0)),b.x),mix(salt20(a+vec2(0,1)),salt20(a+1.),b.x),b.y);
}
vec2 rings20(vec2 uv,float t){
 vec2 g=floor(uv);
 float k=salt20(g);
 vec2 p=fract(uv)-(.32+.36*fract(k*vec2(23.,47.)));
 float phase=fract(k*174.+t*(1.72+k*.57));
 float r=length(p);
 float crest=1.-smoothstep(.0,.049,abs(r-phase*.33));
 return p/(r+.01)*crest*(1.-phase)*smoothstep(.17,.44,k);
}
vec3 powder20(vec2 p,float density20){
 float drift=fleck20(p*vec2(.63,.28)+.35*density20);
 float crystal=fleck20(p*11.5);
 float ridge=fleck20(p*vec2(2.3,5.7)+drift*.37);
 return mix(vec3(.487,.585,.703),vec3(.863,.895,.931),density20*.26+drift*.414+crystal*.113+ridge*.213);
}
