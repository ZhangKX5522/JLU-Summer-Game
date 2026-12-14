shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
#include "res://world/basin.gdshaderinc"
float seed(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));
 q+=dot(q,q.yzx+19.19);
 return fract((q.x+q.y)*q.z);
}
float cells(vec2 p){
 vec2 i=floor(p),f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(seed(i),seed(i+vec2(1,0)),f.x),mix(seed(i+vec2(0,1)),seed(i+1.),f.x),f.y);
}
void vertex(){
 float t=TIME;
 float z=UV.y;
 float flow=.012*sin(UV.x*4.8+z*5.3-t*3.9)+.006*sin(UV.x*13.4+z*15.-t*7.7);
 VERTEX.y+=(1.-campus_season.w)*flow*(1.+2.1*exp(-abs(z-1.2)*1.5));
 // Sink the outer edges into the two lake meshes, with the same shader on
 // both sides of the junction. Only the spill and plunge pool add foam.
 VERTEX.y+=.027-.096*smoothstep(17.,19.,z)-.096*(1.-smoothstep(-15.9,-13.5,z));
 loc=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 float t=TIME;
 float x=UV.x;
 float z=UV.y;
 float slope=COLOR.r;
 float eddy=cells(vec2(x*3.,z*2.8-t*1.7));
 float chop=cells(vec2(x*16.+sin(z*12.-t*3.)*.63,z*13.-t*6.));
 float streak=cells(vec2(x*12.+.21*sin(z*8.-t*6.),z*2.6-t*7.));
 float seam=cells(vec2(x*3.8,z*.55-t*.76));
 float impact=exp(-max(0.,z-1.)*1.19)*smoothstep(.63,1.13,z+.14*eddy);
 float curl=sin(18.*z+5.*eddy-t*6.7+1.13*sin(x*3.));
 float lather=clamp(impact*(.46+.8*eddy+.47*chop+.15*curl)+slope*(.08+streak*.93+seam*.19),0.,1.);
 float foam=smoothstep(.29,.99,lather);
 vec3 n=normalize(vec3((eddy-.5)*.21+(chop-.5)*.134,1.,slope*1.41+.085*curl));
 vec3 albedo,light,normal;
 float rough;
 sample_lake(CAMERA_POSITION_WORLD,VIEW_MATRIX,albedo,light,normal,rough);
 float movement=(1.-campus_season.w)*clamp(impact+slope+.11*exp(-.26*abs(z-2.)),0.,1.);
 float aerated=clamp((1.-campus_season.w)*foam*.9+movement*.09,0.,1.);
 ALBEDO=mix(albedo,vec3(.63,.77,.74),aerated);
 EMISSION=mix(light,vec3(.25,.279,.28)*(.15+.85*campus_sky.z)*(.65+.41*chop),aerated);
 NORMAL=normalize(mix(normal,(VIEW_MATRIX*vec4(n,0.)).xyz,movement));
 ROUGHNESS=rough+.26*aerated;
 METALLIC=.015;
 SPECULAR=.073;
}
