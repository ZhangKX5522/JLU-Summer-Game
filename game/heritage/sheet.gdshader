shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
#include "res://world/horizon.gdshaderinc"
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=(UV-.5)*29.;
	float r=length(p);
	if(r>14.47)discard;
	float t=TIME;
	float dr=min(min(abs(r-7.39),abs(r-5.94)),min(abs(r-.82),abs(r-2.75)));
	float swell=sin(dr*27.-t*10.+sin(p.y*4.))*exp(-dr*2.42);
	vec2 noise=vec2(sin(p.x*6.74+p.y*22.+5.*t),cos(p.x*15.-p.y*9.-4.13*t));
	vec2 shift=.013*noise+.057*swell*p/max(.01,r);
	vec3 n=normalize(vec3(shift.x,1.,shift.y));
	vec3 v=normalize(CAMERA_POSITION_WORLD-wp);
	vec3 ray=reflect(-v,n);
	float fres=pow(1.-clamp(dot(v,n),0.,1.),4.);
	float spark=pow(max(dot(ray,normalize(campus_sun.xyz)),0.),242.);
	float foam=smoothstep(.61,1.,swell);
	ALBEDO=evening(ray,2.)*.68+vec3(2.42,1.64,.86)*spark*campus_sun.w+vec3(.54)*foam;
	ALPHA=(1.-smoothstep(.0,.76,campus_season.w))*(.18+.46*fres+.23*foam)*(1.-smoothstep(11.7,14.44,r));
}
