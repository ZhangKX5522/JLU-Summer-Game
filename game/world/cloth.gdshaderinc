// All dimensions refer to the undeformed 3:2 cloth, with (0,0) at the upper
// hoist. Integrate a unit tangent out from the pole: billowing into a fold
// consumes length instead of stretching the print. The differential in v
// is integrated beside it, so motion, curvature and highlights stay locked.
uniform sampler2D school_ink : filter_linear_mipmap_anisotropic,repeat_disable;

void drape(inout vec3 position,inout vec3 normal,vec2 uv,float tag,float t){
 float u=uv.x, v=uv.y;
 float width=tag==9.?3.8:3.18;
 vec3 pin=position-vec3(width*u,-.24*u,-.47*u);
 float side=round((pin.x-.062)*.2);
 float gust=.52+.27*sin(t*1.21-side*.7)+.21*cos(t*.69+side*.83);
 float yaw=-.085+.103*sin(t*.87-side*.38)+.054*cos(1.78*t+side*.51);
 vec3 along=vec3(cos(yaw),0.,-sin(yaw));
 vec3 away=vec3(sin(yaw),0.,cos(yaw));
 float time=t*(1.+.062*abs(side))-.39*side+.086*sin(1.65*t);
 vec3 freq=vec3(8.6,17.7,30.);
 vec3 bend=vec3(1.51,3.83,-4.86);
 vec3 phase=vec3(.18,1.6,4.2)-time*vec3(5.85,11.41,17.11)+v*bend;
 phase+=vec3(.27,-.52,.4)*sin(v*3.67+time*1.75);
 bend+=vec3(.27,-.52,.4)*3.67*cos(v*3.67+time*1.75);
 float flutter=.925+.12*sin(t*2.13+side*.8);
 float drop=.192+.273*(1.-gust)+.08*sin(time*2.46);
 float wave=.236+.085*sin(time*1.34);
 vec3 pos=vec3(0.);
 vec3 dv=vec3(0.,-2./3.,0.);
 vec3 du=vec3(1.,0.,0.);
 // Midpoint quadrature; use the end sample only for the longitudinal normal.
 for(int i=0;i<=14;i++){
  float s=i==14?u:u*(float(i)+.5)/14.;
  vec3 phi=phase+freq*s;
  vec3 strength=vec3(.844*(.33+.67*s),.432*(.33+.67*s),.249*(.21+.79*s*s))*flutter;
  float theta=dot(sin(phi),strength);
  float dtheta=dot(cos(phi),strength*bend);
  // A shorter travelling curl is concentrated at the free edge.
  float fly=s*s*s*.285;
  float turn=39.*s-21.4*time+7.6*v;
  theta+=fly*sin(turn);
  dtheta+=7.6*fly*cos(turn);
  float pitch=-drop*(.53+.93*s)+wave*s*cos(phi.x)+.096*s*cos(phi.y);
  float dpitch=-wave*s*bend.x*sin(phi.x)-.096*s*bend.y*sin(phi.y);
  float ca=cos(theta),sa=sin(theta),cp=cos(pitch),sp=sin(pitch);
  du=vec3(cp*ca,sp,cp*sa);
  if(i<14){
   pos+=du;
   dv+=u/14.*(dtheta*vec3(-cp*sa,0.,cp*ca)+dpitch*vec3(-sp*ca,cp,-sp*sa));
  }
 }
 pos*=u/14.;
 // The lower corner trails behind the leading one, with the highest
 // frequencies at the fly. Its displacement and derivatives taper to zero
 // at the hoist to keep a clean connection to the pole.
 float tail=34.*u+9.*v-19.5*time+.63*sin(22.*v-12.6*time);
 float bell=u*u*u;
 pos.y+=.012*bell*sin(tail);
 du.y+=.012*(3.*u*u*sin(tail)+34.*bell*cos(tail));
 dv.y+=.012*bell*cos(tail)*(9.+13.86*cos(22.*v-12.6*time));
 // Fans of diagonal tension creases from the two attachment points.
 float envelope=u*(1.-u)*(1.-u);
 float pleat=15.*v+11.4*u+2.*sin(v*PI)-1.75*time;
 float gather=27.*v-9.*u+.92*sin(t*2.+u*7.);
 float corner=.089*sin(pleat)+.026*sin(1.85*pleat+.62)+.046*sin(gather);
 float slope=envelope*(.089*cos(pleat)+.0481*cos(1.85*pleat+.62));
 pos.z+=envelope*corner;
 du.z+=(1.-u)*(1.-3.*u)*corner+11.4*slope+envelope*.046*cos(gather)*(-9.+6.44*cos(t*2.+u*7.));
 dv.z+=slope*(15.+TAU*cos(v*PI))+envelope*.046*cos(gather)*27.;
 mat3 basis=mat3(along,vec3(0.,1.,0.),away);
 position=pin+width*(basis*pos);
 normal=normalize(basis*cross(dv,du));
}

float flag_star(vec2 uv,vec2 pos,float radius,float angle){
 vec2 v=uv-pos;
 float a=abs(mod(atan(v.y,v.x+1e-8)-angle+.62831853,1.25663706)-.62831853);
 float sd=length(v)*sin(a+.31415926)-radius*.30901699;
 float aa=max(.001,fwidth(sd)*.58);
 return 1.-smoothstep(-aa,aa,sd);
}

float print_name(vec2 uv,vec2 center,vec2 span){
 vec2 p=(uv-center)/span+.5;
 float ink=1.-texture(inscription,p).r;
 return ink*step(max(abs(p.x-.5),abs(p.y-.5)),.5);
}

vec3 flag_print(vec2 uv,float tag){
 if(tag==9.){
  vec2 p=vec2(uv.x,1.-uv.y)*vec2(30.,20.);
  float stars=flag_star(p,vec2(5.,15.),3.,PI*.5);
  stars+=flag_star(p,vec2(10.,18.),1.,atan(-3.,-5.))+flag_star(p,vec2(12.,16.),1.,atan(-1.,-7.));
  stars+=flag_star(p,vec2(12.,13.),1.,atan(2.,-7.))+flag_star(p,vec2(10.,11.),1.,atan(4.,-5.));
  return mix(vec3(.543,.002,.006),vec3(1.,.706,.014),min(stars,1.));
 }
 float ink=texture(school_ink,uv).r;
 ink+=print_name(uv,vec2(.53,.515),vec2(.602,.249));
 ink+=print_name(uv,vec2(.218,.309),vec2(.091,.030));
 return mix(vec3(.001,.156,.55),vec3(.98,.985,1.),min(ink,1.));
}
