// Shared directional radiance. World XZ azimuth matches the HDR highlight.
// Limit the peach veil to the low atmosphere, leaving room for blue skylight.
uniform sampler2D skytex : filter_linear_mipmap,repeat_enable;
uniform vec3 sunshine;
vec3 evening(vec3 ray,float lod){
 vec3 s=normalize(sunshine);
 float y=clamp(ray.y,-.12,.99999);
 float mu=max(dot(ray,s),0.);
 float x=.596+(atan(ray.z,ray.x)-atan(s.z,s.x))/TAU;
 float v=.5-asin(max(0.,y))/PI;
 vec3 t=textureLod(skytex,vec2(x,v),lod).rgb;
 // Relative warmth separates clouds from the clear blue sky in the HDR.
 float hot=mu*mu; float back=hot*hot;
 float glow=back*back;
 float altitude=smoothstep(.08,.91,y);
 float cloud=smoothstep(.405-.24*altitude,.875-.14*altitude,t.r/max(.06,t.b));
 float silver=clamp(t.r*.84/(1.+1.92*back+1.72*glow),0.,1.65);
 float rim=clamp((silver-.72)*1.55,0.,1.);
 vec3 clear=mix(vec3(1.19,.518,.30),vec3(.32,.327,.578),smoothstep(.005,.32,y));
 clear=mix(clear,vec3(.038,.119,.286),smoothstep(.19,.87,y));
 clear+=vec3(.785,.30,.076)*hot*(1.-altitude);
 vec3 shadow=mix(vec3(.407,.222,.315),vec3(.14,.139,.267),altitude);
 vec3 light=mix(vec3(1.31,.362,.248),vec3(.96,.343,.358),altitude);
 light+=vec3(.64,.39,.087)*hot;
 vec3 vapor=mix(shadow,light,smoothstep(.29,.946,silver));
 vapor+=vec3(1.35,.76,.304)*rim;
 vec3 sky=mix(clear*clamp(.66+.26*t.b,.76,1.3),vapor,cloud);
 float separation=length(ray-s);
 vec3 aureole=vec3(1.,.501,.103)*(.218*glow+1.31*exp(-separation*6.6));
 vec3 gold=vec3(1.,.526,.149)*max(0.,t.r-2.31)*.132;
 sky*=vec3(1.,1.-.32*back,1.-.49*back)*(1.-.37*back);
 sky+=aureole*.51+gold*.47;
 sky=mix(vec3(.81,.384,.25)+back*vec3(.42,.25,.08),sky,smoothstep(-.035,.099,y));
 sky*=mix(.19,1.,smoothstep(-.12,-.017,y));
 return sky;
}
