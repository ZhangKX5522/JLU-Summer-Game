shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,depth_test_disabled,cull_disabled,fog_disabled,shadows_disabled;
uniform vec2 source;
uniform float blend;
uniform sampler2D depth_tex:hint_depth_texture,repeat_disable,filter_nearest;
void vertex(){
 POSITION=vec4(VERTEX.xy,1.,1.);
}
void fragment(){
 vec2 path=source-SCREEN_UV;
 float d=length(path*vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.));
 float intensity=0.;
 if(d<.551){
  // Godot uses reversed Z. Only sky pixels contribute scattered sunlight.
  float phase=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
  float transmission=0.;
  for(int i=0;i<16;i++){
   float u=(float(i)+phase)*.0625;
   float depth=textureLod(depth_tex,SCREEN_UV+path*u,0.).r;
   transmission+=1.-step(.0000005,depth);
  }
  transmission*=.0625;
  float open_sky=1.-step(.0000005,textureLod(depth_tex,SCREEN_UV,0.).r);
  float falloff=exp(-d*6.4)*(1.-smoothstep(.34,.55,d));
  float rays=transmission*transmission*(1.-open_sky*.86);
  intensity=falloff*rays*.365;
  float disc=0.;
  for(int j=0;j<5;j++){
   float angle=float(j)*1.256637;
   vec2 tap=source+vec2(cos(angle),sin(angle))*.0046;
   disc+=1.-step(.0000005,textureLod(depth_tex,tap,0.).r);
  }
  intensity+=disc*.012*falloff;
 }
 ALBEDO=vec3(1.,.563,.193)*intensity*blend;
 ALPHA=1.;
}
