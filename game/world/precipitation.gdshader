shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,shadows_disabled;
global uniform vec4 campus_air;
// Optional horizontal exclusion rectangle for windows viewed from indoors.
uniform vec4 shelter = vec4(0.);
uniform float ground_y = -10000.;
varying vec2 strength;
void vertex(){
 vec4 a=INSTANCE_CUSTOM;
 float flake=step(campus_air.x/max(.00001,campus_air.x+campus_air.y),a.w);
 float seed=fract(18.714*a.z+9.21*a.y);
 float t=TIME+seed*177.;
 vec3 velocity=mix(vec3(.60+seed,-10.-4.*seed,-.34-.48*a.y),vec3(.54,-.78-.95*seed,-.27),flake);
 vec3 drift=velocity*t+flake*vec3(.68*sin(t*1.7+a.w),.15*cos(t*2.),.93*cos(.71*t));
 vec3 span=vec3(36.,22.,36.);
 vec3 p=mod(a.xyz*span+drift-CAMERA_POSITION_WORLD,span)-span*.5;
 float d=length(p);
 vec3 center=mat3(VIEW_MATRIX)*p;
 vec2 axis=normalize((mat3(VIEW_MATRIX)*velocity).xy+vec2(.0001));
 vec2 xy=UV-.5;
 float w=mix(.006+.006*a.y,.014+.044*seed*seed,flake);
 float h=mix(.092+.173*seed,w,flake);
 center.xy+=axis*xy.y*h+vec2(-axis.y,axis.x)*xy.x*w;
 POSITION=PROJECTION_MATRIX*vec4(center,1.);
 strength=vec2(flake,(1.-smoothstep(9.,17.,d))*smoothstep(.81,2.31,d)*(campus_air.x+campus_air.y));
 if(shelter.z>shelter.x){
   vec3 world=CAMERA_POSITION_WORLD+p;
   if(world.y<ground_y || (all(greaterThan(world.xz,shelter.xy)) && all(lessThan(world.xz,shelter.zw)))){
     POSITION=vec4(2.,2.,2.,1.);
     strength=vec2(0.);
   }
 }
}
void fragment(){
 vec2 p=UV*2.-1.;
 float profile=1.-smoothstep(.01,1.,dot(p,p));
 profile*=mix(.8-.45*p.y,1.,strength.x);
 ALBEDO=mix(vec3(.56,.72,.92),vec3(1.1,1.19,1.32),strength.x)*(1.-.67*campus_air.z);
 ALPHA=profile*strength.y*mix(.44,.89,strength.x);
}
