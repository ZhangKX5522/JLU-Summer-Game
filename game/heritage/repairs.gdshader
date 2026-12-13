shader_type spatial;
render_mode unshaded, depth_draw_never, fog_disabled;
uniform sampler2D grain: filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 street;
varying flat vec2 band;
#include "res://world/grade.gdshaderinc"
void vertex(){
	VERTEX.y+=datum((MODEL_MATRIX*vec4(VERTEX,1.)).xz);
	street=VERTEX.xz;
	band=UV2;
}
void fragment(){
	vec4 salt=texture(grain,street*.741);
	vec3 broad=texture(grain,street*.103).rgb;
	float fade=1.-smoothstep(18.,52.,length(VERTEX));
	float wear=clamp(.51+salt.r*.53+salt.a*.21+(.5-broad.b)*.65,0.,1.12);
	float side=abs(UV.x*2.-1.);
	float radii=length(UV-.5)*2.;
	float damage=0.;
	if(band.x<.5){
		// Grit under the kerb lip accumulates towards the shadow line.
		damage=pow(max(0.,1.-side),2.26)*wear;
	}else if(band.x<1.5){
		float taper=smoothstep(.0,.102,min(UV.y,1.-UV.y));
		damage=(1.-smoothstep(.23,.97,side+salt.g*.22-.11))*wear*taper;
		damage*=1.-smoothstep(.36,1.8,fwidth(UV.x));
	}else if(band.x<2.5){
		damage=(1.-smoothstep(.84,1.,side))*.74*wear;
	}else{
		vec2 rect=abs(UV-.5)*vec2(.73,1.04)-vec2(.224,.381);
		float metric=band.x<3.5?radii*.569-.39:length(max(rect,vec2(0.)));
		float edge=max(0.,metric+.065*(salt.r-.5));
		damage=(.66*exp(-edge*47.)+.25*exp(-edge*19.))*wear;
	}
	ALBEDO=vec3(.007,.006,.005);
	ALPHA=clamp(damage*fade*band.y,0.,.72);
}
