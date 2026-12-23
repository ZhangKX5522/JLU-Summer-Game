// Shared directional radiance. World XZ azimuth matches the HDR highlight.
// Limit the peach veil to the low atmosphere, leaving room for blue skylight.
uniform sampler2D skytex : filter_linear_mipmap,repeat_enable;
#include "res://world/clouds.gdshaderinc"
global uniform vec4 campus_sun;
global uniform vec4 campus_air;
global uniform vec4 campus_sky;
global uniform vec4 campus_season;
// Each capture has four cardinal faces. Pack two captures across so
// the 512px probes also fit devices with an 8192px texture limit.
vec2 probe_uv(float row,float face,vec2 tile){
 return (tile+vec2(face+4.*mod(row,2.),floor(row*.5)))/vec2(8.,10.);
}
// Match the baked shoreline/streets to the current illuminant. The captured
// silhouette is retained, but the sunset in the top of each probe is removed.
vec3 adapt_probe(vec3 c){
 float l=dot(c,vec3(.25,.62,.13));
 float green=smoothstep(.002,.061,c.g-c.r*.82);
 vec3 autumn=mix(c,l*vec3(1.77,1.03,.223),green*.87);
 c=mix(c,autumn,campus_season.z);
 c=mix(c,mix(vec3(l),vec3(.55,.67,.76),.24),campus_season.w*.82);
 c=mix(c,l*vec3(.9,1.,1.13),campus_sky.w*.54);
 return c*mix(vec3(.066,.125,.268),vec3(1.),campus_sky.z);
}
vec3 evening(vec3 ray,float lod){
 vec3 s=normalize(campus_sun.xyz);
 float y=clamp(ray.y,-.12,.99999);
 float mu=max(dot(ray,s),0.);
 float x=.596+(atan(ray.z,ray.x+.000001)-.568)/TAU+TIME*.00024;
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
 // Only the moving sun may burn through the clouds. Suppress the baked sun.
 vec3 gold=vec3(1.,.526,.149)*min(max(0.,t.r-2.31),5.7)*.132*glow;
 sky*=vec3(1.,1.-.32*back,1.-.49*back)*(1.-.37*back);
 sky+=aureole*.51+gold*.47;
 sky=mix(vec3(.81,.384,.25)+back*vec3(.42,.25,.08),sky,smoothstep(-.035,.099,y));
 // Two layers use the same cloud plates in the dome, glass and water.
 float blue=smoothstep(-.04,.62,y);
 vec3 zenith=mix(vec3(.465,.717,1.02),vec3(.027,.165,.514),pow(blue,.41));
 vec3 white=mix(vec3(.383,.508,.728),vec3(1.32,1.47,1.61),clamp(silver,.0,1.));
 float wisps=textureLod(skytex,vec2(x*.999+TIME*.00009+.43,v*.8+.07),lod+1.1).r;
 // Keep the distant cloud base blue, even on the sunlit side of the HDR.
 float veil=smoothstep(.03,.38,y);
 float broken=smoothstep(.13,1.,wisps);
 white*=.77+.22*broken+.04*mu;
 vec3 noon=mix(zenith,white,smoothstep(.16,.92,cloud)*mix(.11,.95,veil))+vec3(.32,.25,.18)*pow(mu,8.);
 noon+=vec3(1.,.91,.69)*.78*exp(-separation*7.);
 // Cooler anti-solar horizon and a thin band of scattered light at sunrise.
 float away=(1.-back)*smoothstep(.008,.24,y)*(1.-smoothstep(.24,.45,y));
 sky=mix(sky,vec3(.335,.406,.687)+.14*broken,.36*away);
 // Keep the high, off-axis evening clouds distinct from sunlit mist.
 float falloff=smoothstep(.096,.48,y)*(1.-.8*back);
 sky*=mix(vec3(1.),vec3(.79,.77,.93),falloff*(1.-.48*broken));
 float east=smoothstep(.0,.38,-s.x);
 sky=mix(sky,sky*vec3(.86,.94,1.14)+vec3(.07,.086,.139),east*.79);
 vec3 clear_day=mix(sky,noon,campus_sky.x);
 vec3 evening_blue=mix(vec3(.69,.37,.265),vec3(.036,.10,.27),smoothstep(-.05,.32,y));
 evening_blue+=cloud*vec3(.132,.082,.057)+vec3(.38,.14,.03)*back;
 clear_day=mix(evening_blue,clear_day,max(campus_sky.x,campus_sky.y));
 vec3 blue_hour=mix(vec3(.067,.084,.139),vec3(.004,.011,.037),smoothstep(-.02,.58,y));
 blue_hour+=cloud*vec3(.014,.016,.026)*(.41+.58*silver);
 sky=mix(blue_hour,clear_day,campus_sky.z);
 float layer=clamp(.27*cloud+.16*silver+.23*min(wisps,1.),.0,1.);
 vec3 rain=mix(vec3(.64,.75,.86),vec3(.19,.264,.36),smoothstep(-.05,.59,y));
 rain*=.68+.71*layer+.16*campus_air.y;
 rain*=mix(vec3(.071,.093,.14),vec3(1.),campus_sky.z);
 sky=mix(sky,rain,campus_sky.w);
 // A second high band passes through the same moving shadow field as the ground.
 vec2 layer_uv=ray.xz*(87./max(.19,y+.18));
 float haze=1.-cloud_light(vec3(layer_uv.x,0.,layer_uv.y));
 sky=mix(sky,vec3(.67,.76,.93),haze*.49*smoothstep(.08,.57,y)*campus_sky.z);
 sky*=mix(.19,1.,smoothstep(-.12,-.017,y));
 return sky;
}
