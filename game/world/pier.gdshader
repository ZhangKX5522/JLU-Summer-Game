shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D fibre : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D crown : filter_linear_mipmap, repeat_disable;
varying vec2 campus;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	campus=(vec2(p.x,-p.z)+vec2(1792.5,256.5))/vec2(3072.,2048.);
}
float hash(float k){
	return fract(52.982*fract(k*.0371827));
}
global uniform vec4 campus_season;
global uniform vec4 campus_air;
global uniform vec4 campus_local;
void fragment(){
	// U is the span of each transverse board in metres, V counts planks.
	float row=floor(UV.y);
	float a=hash(row);
	float s=fract(UV.y);
	float footprint=fwidth(UV.y);
	float close=1.-smoothstep(.23,1.,footprint);
	float edge=min(s,1.-s);
	float gap=smoothstep(.004,.035+.15*footprint,edge);
	float t=UV.x;
	float phase=t*4.+a*37.;
	float knot=exp(-pow(abs(t-.21-a*1.7)*11.,2.)-pow(abs(s-.5)*3.8,2.));
	float grain=s*29.+1.47*sin(phase)+2.35*knot+1.27*sin(phase*.48);
	float silk=sin(grain)+.29*sin(2.75*grain);
	vec2 tc=vec2(t*.27+a,s*.21+a*3.2);
	float wood=textureGrad(fibre,tc,dFdx(UV)*vec2(.27,.21),dFdy(UV)*vec2(.27,.21)).r;
	vec2 fastener=vec2(min(abs(t-.164),abs(t-1.996)),(abs(s-.5)-.224)*.164);
	float cap=(1.-smoothstep(.004,.009,length(fastener)))*close;
	float lip=(smoothstep(.012,.025,edge)-smoothstep(.025,.061,edge))*sign(.5-s);
	vec3 base=mix(vec3(.242,.097,.035),vec3(.455,.226,.088),mix(.48,a,close));
	if(UV.y < -50.)base*=vec3(.49,.49,.54);
	float wear=.86+wood*1.73+close*(silk*.043-knot*.38);
	ALBEDO=mix(base*wear,vec3(.068,.056,.046),cap)*mix(.961,.22+.78*gap,close);
	AO=(1.-.57*texture(crown,campus).r)*(.78+.22*gap);
	vec2 along=normalize(vec2(dFdx(UV.y),dFdy(UV.y))+vec2(1e-6));
	NORMAL=normalize(NORMAL+vec3(along.x,-along.y,0.)*close*(lip*.31+.039*silk));
	METALLIC=.52*cap;
	ROUGHNESS=.535+.14*wood+.07*a-.18*cap;

 float coat=campus_season.w*smoothstep(.29,.82,(mat3(INV_VIEW_MATRIX)*NORMAL).y)*(.86+.13*(wood));
 float wetness=campus_local.x*(1.-coat);
 ALBEDO=mix(ALBEDO*(1.-.28*wetness),vec3(.68,.758,.842),coat);
 ROUGHNESS=mix(ROUGHNESS*(1.-.47*wetness),.82,coat);
}
