shader_type spatial;
uniform sampler2D fibre:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 p;
float hash(vec2 q){return fract(sin(dot(q,vec2(31.48,51.26))) * 412.33);}
void vertex(){p=VERTEX;}
void fragment(){
 vec2 u=(p.xz+vec2(9.,3.))*vec2(5.,.5);
 vec2 k=floor(u);
 float a=hash(k);
 vec2 q=fract(u);
 float bevel=min(min(q.x,1.-q.x),min(q.y,1.-q.y)*10.);
 float nail=1.-smoothstep(.015,.044,length(vec2(abs(q.x-.5)-.294,min(q.y,1.-q.y)*10.-.147)));
 float seam=smoothstep(.006,.032,bevel);
 vec3 wood=texture(fibre,vec2(p.x*.47+a,p.z*.21)*.73).rgb;
 float grain=sin(p.x*185.+sin(p.z*1.84+p.x*18.)*2.1);
 ALBEDO=mix(vec3(.186,.079,.036)*(.74+wood.r*2.+grain*.047+a*.37),vec3(.09,.076,.065),nail)*(.32+.68*seam);
 float edge=(smoothstep(.01,.02,bevel)-smoothstep(.02,.034,bevel))*sign(.5-q.x);
 NORMAL=normalize(NORMAL+TANGENT*(.36*edge+.04*grain));
 METALLIC=.48*nail;ROUGHNESS=.54+.19*wood.r;
}
