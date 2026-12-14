shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D grain : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D foundry : filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 pos;
varying flat vec2 kind;
#include "res://world/grade.gdshaderinc"
void vertex(){
	VERTEX.y+=datum((MODEL_MATRIX*vec4(VERTEX,1.)).xz);
	pos=VERTEX;
	kind=UV2;
}
global uniform vec4 campus_season;
global uniform vec4 campus_air;
void fragment(){
	vec4 stone=texture(grain,pos.xz*1.23+pos.y*.71);
	if(kind.x<.5){
		float height=smoothstep(.03,.15,pos.y);
		float grime=(.58+.42*height)*(.53+stone.r*.75+stone.a*.16);
		ALBEDO=vec3(.30,.279,.247)*kind.y*grime;
		ROUGHNESS=.784;
		AO=.6+.4*height;
	}else if(kind.x>4.5){
		// Slotted channel iron and raised rivet heads at the plaza inlet.
		float halfspan=abs(UV.x-.5);
		float pitch=abs(fract(UV.y/.060)-.5);
		float fw=min(.42,.42*fwidth(UV.y/.060));
		float slot=(1.-smoothstep(.18-fw,.27+fw,pitch))*(1.-smoothstep(.29,.32,halfspan));
		slot=mix(slot,.32*(1.-smoothstep(.29,.34,halfspan)),smoothstep(7.,25.,length(VERTEX)));
		float stud=1.-smoothstep(.004,.007,length(vec2((halfspan-.41)*.18,fract(UV.y+.5)-.5)));
		float frame=smoothstep(.315,.38,halfspan);
		ALBEDO=mix(vec3(.083,.083,.075),vec3(.136,.132,.121),frame)*(.77+stone.r*.54)*(1.-slot*.94)+.093*stud;
		AO=1.-slot*.93;
		METALLIC=.44+.18*stud;
		ROUGHNESS=.62-.09*frame+.13*stone.b;
	}else if(kind.x>3.5){
		ALBEDO=vec3(.062,.059,.051)*kind.y*(.81+.36*stone.b);
		ROUGHNESS=.48+.27*stone.r;
		METALLIC=.67;
	}else if(kind.x>2.5){
		// Dressed stone with a narrow joint between individual blocks.
		float t=UV.y*.903;
		float slope=min(.08,.55*fwidth(t));
		float joint=(1.-smoothstep(.001-slope,.005+slope,abs(fract(t+.5)-.5)));
		joint*=1.-smoothstep(12.,28.,length(VERTEX));
		float piece=fract(sin(floor(t)*7.197+kind.y*2.)*3317.3);
		float dirt=.83+.42*stone.g+.22*stone.r-.24*stone.b;
		ALBEDO=vec3(.288,.263,.224)*dirt*(1.-joint*.61)*kind.y*(.88+.17*piece)*(.54+.46*UV.x);
		NORMAL=normalize(NORMAL+vec3(dFdx(stone.g),-dFdy(stone.g),0.)*.39*(1.-smoothstep(4.,24.,length(VERTEX))));
		AO=.55+.45*UV.x;
		ROUGHNESS=.706+.161*stone.r;
	}else{
		vec2 q=UV;
		float radius=length((q-vec2(365./1024.,.5))*vec2(1024.,768.));
		if(kind.x<1.5 && radius>350.)discard;
		vec3 iron=texture(foundry,q).rgb;
		float relief=iron.r;
		float patina=smoothstep(.61,.97,stone.b+.146*stone.r);
		vec3 raw=mix(vec3(.076,.083,.083),vec3(.124,.071,.032),patina);
		float edge=.25+.75*smoothstep(.06,.54,relief);
		ALBEDO=raw*edge*(.65+.68*stone.g)*(.18+1.97*relief);
		AO=.47+.53*edge;
		METALLIC=.52*edge;
		ROUGHNESS=.78-.39*relief+.15*patina;
		vec2 slope=(iron.gb-.5)*1.34;
		float c=cos(kind.y),s=sin(kind.y);
		vec3 n=normalize(vec3(slope.x*c+slope.y*s,1.,-slope.x*s+slope.y*c));
		NORMAL=normalize(mat3(VIEW_MATRIX)*n);
	}

 float coat=campus_season.w*smoothstep(.29,.82,(mat3(INV_VIEW_MATRIX)*NORMAL).y)*(.86+.13*(stone.r));
 // Keep covers and drainage slots legible in the cleared carriageway.
 if(kind.x>.5 && kind.x<2.5)coat*=.086;
 float wetness=campus_air.x*(1.-coat);
 ALBEDO=mix(ALBEDO*(1.-.28*wetness),vec3(.68,.758,.842),coat);
 ROUGHNESS=mix(ROUGHNESS*(1.-.47*wetness),.82,coat);
}
