shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D mineral : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D etch : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 local;
varying vec3 normal_at;
varying flat vec2 slab;
void vertex(){
	local=VERTEX;
	normal_at=NORMAL;
	slab=UV;
}

vec4 granite(vec3 pos,vec3 blend){
	return texture(mineral,pos.xy)*blend.z+texture(mineral,pos.zy)*blend.x+texture(mineral,pos.xz)*blend.y;
}
global uniform vec4 campus_season;
global uniform vec4 campus_air;
void fragment(){
	bool east=slab.y>.5;
	vec3 p=local;
	vec3 n=normalize(normal_at);
	vec3 w=pow(abs(n),vec3(4.));
	w/=max(.0001,w.x+w.y+w.z);
	vec4 rock=granite(p*.275+vec3(.32,.235,.14),w);
	vec4 grain=granite(p*1.41+vec3(.21,.235,.66),w);
	float tint=(rock.b-.5)*.41+(grain.b-.5)*.14;
	float streak=texture(mineral,p.xy*vec2(.253,.041)+vec2(.33,.76)).b;
	float seep=smoothstep(.58,.92,streak)*(1.-smoothstep(.36,2.91,p.y));
	float coarse=(east?.61:1.)*(rock.r-.46);
	float fine=grain.r-.46;
	float base=slab.x;
	vec3 stone=east?vec3(.526,.45,.357):vec3(.372,.345,.301);
	float occlusion=1.;
	if(base>1.5){
		stone=base<2.5?vec3(.341,.323,.287):vec3(.236,.228,.213);
		// Continuous tool-cut joints and a dark contact fillet at each level.
		float dist=abs(fract(p.x/(base<2.5?2.2:2.0375)+(base<2.5?.5:0.))-.5)*2.1;
		float joint=1.-smoothstep(.001,.0045+fwidth(dist)*.67,dist);
		occlusion-=joint*.53*max(abs(n.z),abs(n.y));
		vec2 upper=base<2.5?vec2(7.45,.625):vec2(7.7,1.27);
		float edge=length(max(abs(p.xz)-upper,vec2(0.)));
		occlusion*=1.-max(0.,n.y)*.39*exp(-edge*10.);
		occlusion*=.67+.33*smoothstep(-.02,.23,p.y-(base<2.5?.291:.019));
	}else{
		float ground=east?.815:.24;
		occlusion*=.52+.48*smoothstep(ground-.04,ground+(east?.19:.53),p.y);
	}
	stone*=vec3(1.+tint*.55,1.+tint*.1,1.-tint*.43);
	float damp=(east?.1:.18)*(1.-smoothstep(.25,.72,p.y))*smoothstep(.27,.59,rock.b);
	stone*=max(.23,1.+coarse*.91+fine*.72-.19*seep-damp);
	float bright=smoothstep(.81,.94,grain.a);
	float pigment=0.;
	float polish=0.;
	if(base<.5){
		vec2 brush=east?vec2(p.x*(4.4064/9.8),1.5345+(p.y-1.9)*(1.254/1.92)):p.xy;
		vec2 uv=vec2((brush.x+2.4)/4.8,(2.53-brush.y)/2.4);
		vec4 field=texture(etch,uv);
		pigment=field.r;
		vec2 slope=(field.ba-.5)*2.;
		n=normalize(n+vec3(slope*(east?.83:1.12),0.));
		// Deposit ages toward the groove shoulder. Darken near the exposed lip.
		float bevel=max(0.,field.r-field.g);
		occlusion*=1.-.63*bevel-.11*field.g-(east?.19:.065)*length(slope);
		stone*=1.+.27*max(0.,field.g-field.r);
		vec3 cinnabar=(east?vec3(.668,.024,.013):vec3(.379,.011,.006))*(.94+.19*fine+.31*coarse+.083*grain.b);
		stone=mix(stone,cinnabar,pigment);
		polish=pigment*.14;
	}
	vec3 axis=normalize((mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX)*n);
	float relief=grain.g+.92*rock.g;
	vec2 bump=clamp(vec2(dFdx(relief),-dFdy(relief)),vec2(-.145),vec2(.145));
	NORMAL=normalize(axis+vec3(bump,0.)*(east?.41:.71)*(1.-.52*pigment)*(1.-smoothstep(5.,30.,length(VERTEX))));
	ALBEDO=stone*(.51+.49*occlusion);
	AO=occlusion;
	ROUGHNESS=clamp(.688-polish+.20*(rock.a-.5)-.225*bright,.29,.91);
	SPECULAR=.344+bright*.26;

 float coat=campus_season.w*smoothstep(.29,.82,n.y)*(.86+.13*(grain.r));
 float wetness=campus_air.x*(1.-coat);
 ALBEDO=mix(ALBEDO*(1.-.28*wetness),vec3(.68,.758,.842),coat);
 ROUGHNESS=mix(ROUGHNESS*(1.-.47*wetness),.82,coat);
}
