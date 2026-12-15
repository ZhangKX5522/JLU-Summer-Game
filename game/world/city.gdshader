shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D granite_albedo : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D granite_relief : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D granite_wear : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D plaster_albedo : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D plaster_relief : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D plaster_wear : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cement_albedo : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cement_relief : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cement_wear : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wood_albedo : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wood_relief : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wood_wear : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D t_grass : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D t_road : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D t_brick : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D t_stone : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D inscription : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D shade : filter_linear_mipmap,repeat_disable;
uniform sampler2D reflected_campus:source_color,filter_linear_mipmap,repeat_disable;
uniform float bounce=1.;
#include "res://world/horizon.gdshaderinc"
uniform sampler2D crown:filter_linear_mipmap,repeat_disable;
uniform sampler2D survey:filter_linear,repeat_disable;
uniform sampler2D asphalt_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D slabs_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D brick_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D leaf_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;

varying vec3 wp;
varying float relative_y;
varying vec3 wn;
varying flat float kind;
varying flat float bed;
float h(vec2 p){
 vec3 p3=fract(vec3(p.xyx)*.1031); p3+=dot(p3,p3.yzx+33.33);return fract((p3.x+p3.y)*p3.z);
}
float noise2(vec2 p){
 vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);
}
#include "res://world/cloth.gdshaderinc"
#include "res://world/weathering.gdshaderinc"
vec2 campus(vec2 p){return (vec2(p.x,-p.y)+vec2(1792.5,256.5))/vec2(3072,2048);}
#include "res://world/grade.gdshaderinc"
void vertex(){
 kind=round(COLOR.a*255.);
 // The old Mayflower flower heads and box plants share the static
 // geometry. Fold only these plants into the bed when the fountain is off.
 bed=0.;
 if(abs(VERTEX.x+1067.797)<17. && abs(VERTEX.z+1023.844)<17.){
  float r=length(VERTEX.xz-vec2(-1067.797,-1023.844));
  if(r>14.44 && r<16.25 && VERTEX.y>.17 && VERTEX.y<.68){
   bool petal=COLOR.r>.74 && COLOR.g<.90 && COLOR.b<.55;
   bool bush=COLOR.g>COLOR.r*1.1 && COLOR.b<COLOR.g*.71;
   if(petal || bush){
    bed=petal?2.:1.;
    float trim=petal?.28:.149;
    VERTEX.y-=trim*smoothstep(.0,.67,campus_season.w);
   }
  }
 }
 if(kind==9. || kind==10.)drape(VERTEX,NORMAL,UV2,kind,TIME);
 if(kind==11.){VERTEX.y=.68+(VERTEX.y-.68)*(.98+.095*sin(TIME*1.44+VERTEX.x*.12));}
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 relative_y=wp.y-datum(wp.xz);
 wn=MODEL_NORMAL_MATRIX*NORMAL;
}
// Four 90-degree faces per capture. Intersect the view reflection
// with the local street envelope to retain parallax on low windows.
vec3 from_campus(vec3 ray, vec3 world, vec3 fallback,float blur){
 float row=world.x< -40.?0.:(world.x>40.?2.:1.);
 vec3 anchor=vec3((row-1.)*83.,4.,row==1.?-175.:-149.);
 float depth=36.;
 if(world.z < -248.){
  if(length(world.xz-vec2(-1162.,-875.))<91.){
   row=12.;anchor=vec3(-1134.,5.,-915.);depth=62.;
  }else if(length(world.xz-vec2(-701.,-1174.))<90.){
   row=13.;anchor=vec3(-748.,4.,-1180.);depth=49.;
  }else if(world.x< -470. && world.x> -570. && world.z< -653. && world.z> -873.){
   row=14.;anchor=vec3(-520.,3.,-744.);depth=36.;
  }else if(world.x> -280. && world.z< -946.){
   row=15.;anchor=vec3(-179.,3.,-1010.);depth=41.;
  }else if(world.x< -1240. && world.z< -1120.){
   row=11.;anchor=vec3(-1371.,4.,-1220.);depth=54.;
  }else if(length(world.xz-vec2(-321.,-932.))<82.){
   row=8.;anchor=vec3(-321.,4.,-967.);depth=31.;
  }else if(length(world.xz-vec2(-948.,-1074.))<81.){
   row=9.;anchor=vec3(-964.,4.,-1091.);depth=52.;
  }else if(length(world.xz-vec2(-905.,-762.))<81.){
   row=10.;anchor=vec3(-905.,4.,-743.);depth=49.;
  }else if(world.x< -825.){
   row=6.; anchor=vec3(-1070.,4.,-1001.);depth=106.;
  }else if(world.x< -321.){
   row=7.; anchor=vec3(-610.,4.,-892.);depth=85.;
  }else if(world.z< -777.){
   row=3.;anchor=vec3(114.,4.,-811.);depth=35.;
  }else if(world.z< -537.){
   row=5.;anchor=vec3(144.,4.,-687.);depth=50.;
  }else{
   row=4.;anchor=vec3(0.,4.,-314.);depth=63.;
  }
 }
 vec3 diff=world-anchor;
 float d=length(diff.xz);
 vec3 offset=diff*min(1.,depth*.64/max(d,.001));
 vec3 v=normalize(offset+ray*depth);
 float col=0.;
 float y=0.;
 float x=0.;
 if(abs(v.z)>abs(v.x)){
  col=v.z>0.?0.:2.;x=-v.x/v.z;y=-v.y/abs(v.z);
 }else{
  col=v.x>0.?1.:3.;x=v.z/v.x;y=-v.y/abs(v.x);
 }
 vec2 uv=vec2(x,y)*.5+.5;
 vec2 coord=(vec2(col,row)+clamp(uv,vec2(.014),vec2(.986)))/vec2(4.,16.);
 vec3 captured=textureLod(reflected_campus,coord,blur).rgb;
 float weight=(1.-smoothstep(.79,1.02,abs(y)))*mix(.36,1.,1.-smoothstep(depth*.7,depth*2.6,d));
 return mix(fallback,adapt_probe(captured)*vec3(.93,1.022,1.046),weight*bounce);
}
void fragment(){
 vec3 n=normalize(wn);
 // Some paired retaining faces are wound in opposite directions.
 // Decide from the geometric normal, independently of the renderer's
 // two-sided view normal; a second flip turns the ramp face black.
 if(dot(n,CAMERA_POSITION_WORLD-wp)<0.)n=-n;
 NORMAL=normalize(mat3(VIEW_MATRIX)*n);
 vec2 w=wp.xz;
 vec3 ax=abs(n.y)>.65?vec3(1.,0.,0.):normalize(vec3(n.z,0.,-n.x)+.000001);
 vec3 ay=abs(n.y)>.65?vec3(0.,0.,1.):vec3(0.,-1.,0.);
 vec2 dn=vec2(0.);
 vec2 q=abs(n.y)>.65?w:vec2(dot(w,normalize(vec2(n.z,-n.x)+.000001)), -relative_y);
 vec3 col=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
 float rough=UV.x,metal=UV.y;
 float dist=length(VERTEX);
 float occ=1.;float detail=0.;
 float porosity=0.;
 float fine=1.-smoothstep(5.,35.,dist);
 if(kind==30.){
  // Local coordinates follow each actual shoot. Preserve the silhouette
  // when subpixel needles merge, rather than popping between meshes.
  float side=abs(UV.x-.5)*2.;
  float line=(UV.y-.32*side)*9.;
  float aa=clamp(fwidth(line),.005,.48);
  float lateral=abs(fract(line+.063*sin(17.*UV.y))-.5);
  float resolved=1.-smoothstep(.19,.49,aa);
  if(lateral<.105*resolved*smoothstep(.23,.93,side)) discard;
  float ribs=1.-smoothstep(.014,.072+aa,lateral);
  float spine=1.-smoothstep(.02,.094+fwidth(side),side);
  float through=pow(max(0.,dot(normalize(wp-CAMERA_POSITION_WORLD),normalize(campus_sun.xyz))),3.);
  col*=.84+.27*UV.y+.27*resolved*(ribs+spine)+.17*noise2(w*6.8+relative_y);
  EMISSION=col*vec3(1.09,.92,.45)*(.056+through*.58);
  rough=.83;
  metal=0.;
 }else if(kind==24.){
  float scar=noise2(q*vec2(13.,2.)+noise2(q*vec2(3.,2.)));
  float fissure=noise2(q*vec2(65.,6.)+scar*1.7);
  col*=.42+.6*scar+.69*fissure;
  float lime=(abs(wp.x)<40. && abs(wp.z+248.)<5.)?.08:.68;
  col=mix(col,vec3(.395,.365,.322)*(.39+.67*fissure),lime*(1.-smoothstep(.52,.67,relative_y+scar*.2)));
  rough=.94;
 }else if(kind==23.){
  // Galvanized chain link. Use a stable 3D lattice, including on the
  // reverse side of a panel. Dither the subpixel coverage in the distance.
  vec2 net=vec2(q.x+q.y,q.x-q.y)*8.75;
  vec2 footprint=max(fwidth(net),vec2(.0005));
  vec2 wire=abs(fract(net+.5)-.5);
  vec2 coverage=1.-smoothstep(vec2(.027)-footprint*.45,vec2(.027)+footprint*.45,wire);
  coverage=mix(coverage,vec2(.054),smoothstep(vec2(.24),vec2(.74),footprint));
  float density=(coverage.x+coverage.y-coverage.x*coverage.y)*(1.-smoothstep(58.,115.,dist));
  if(density<=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715)))))discard;
  col*=.84+.52*(1.-smoothstep(.003,.018,min(wire.x,wire.y)));
  rough=.37;metal=.54;
 }else if(kind==1.){
  vec2 key=w*.34;
  vec3 a=texture(t_grass,key).rgb;
  vec3 b=texture(t_grass,w.yx*.091).rgb;
  float patchy=.62*noise2(w*.061)+.38*noise2(.31*w);
  float herbs=noise2(w*.71+.74*noise2(w*.17));
  vec3 dye=mix(vec3(.022,.101,.017),vec3(.145,.245,.055),smoothstep(.18,.85,patchy));
  vec3 field=(.58+.22*herbs)*dye+(a*.83+b*.39)*vec3(.225,.405,.26);
  col=mix(field,col,.12)*vec3(.825,.95,.91)*(.69+.46*herbs);
  // The two staggered rows of 2.28 m openings at the sports hall.
  // Match tools/paving26.py:planting, then feather the damp soil into
  // grass well inside each stone lip. The holes are in the actual mesh.
  if(w.x>128. && w.x<164. && w.y< -575. && w.y> -764.){
   float side=step(5.,w.x-151.-.105*(w.y+580.));
   float cy=577.5+side*1.15;
   cy+=9.12*clamp(round((-w.y-cy)/9.12),0.,20.);
   vec2 delta=w-vec2(151.-.105*(cy-580.)+side*10.,-cy);
   float radius=length(delta);
   float earth=1.-smoothstep(.39,.99,radius+.29*(herbs-.5)+.25*(a.g-b.g));
   vec3 humus=vec3(.079,.048,.025)*(.58+1.55*a.r+.42*herbs);
   col=mix(col,humus,earth)*mix(.43,1.,smoothstep(.19,.66,radius));
  }
  if(w.x< -268. && w.x>-380. && w.y< -626. && w.y> -801.)col*=.9+.15*smoothstep(.47,.5,fract((w.x*.18+w.y*.984)/11.66));
  dn=(texture(leaf_n,key).rg*2.-1.)*.47*fine;
  rough=.965; SPECULAR=.012;
  // Contact darkening under the grass, tapering off with the outer ring.
  col*=.82+.18*smoothstep(16.,54.,dist);
 }else if(kind==2. || kind==13.){
  vec2 streetUV=q*.158;
  vec3 a=texture(t_road,streetUV).rgb;
  vec3 grain=texture(t_road,q*.932+vec2(.3,.79)).rgb;
  float wear=noise2(w*.372+vec2(noise2(w*1.3))*.158);
  float grime=noise2(q*2.53);
  float soil=textureLod(survey,campus(w),0.).a*9.444;
  float border=1.-smoothstep(.62,1.72,soil);
  float groove=1.-smoothstep(.08,.53,abs(fract((soil+wear*.14)*.625+.14)-.5));
  float track=mix(1.,.86+.20*groove,smoothstep(.6,1.65,soil));
  col=(a*.76+vec3(.024,.026,.029)+grain*.14)*(.77+.31*wear+.18*grime)*track;
  col=mix(col,col*vec3(1.46,1.21,.925),border);
  float cracks=noise2(q*.46+vec2(.14*grime+.106*noise2(w*11.)));
  float scar=(1.-smoothstep(.0004,.0031+fwidth(cracks)*.42,abs(cracks-.47)))*smoothstep(.38,.78,wear)*fine;
  // Worn bitumen, compacted gravel along tyre paths and colder repairs.
  vec3 gravel=texture(t_road,q.yx*vec2(-.229,.261)+vec2(.49,.68)).rgb;
  float aggregate=smoothstep(.054,.278,grain.g);
  float old=smoothstep(.32,.75,wear+.38*(gravel.r-a.r));
  col*=mix(vec3(.82,.885,.945),vec3(1.08,1.033,.973),old);
  col+=fine*(grain-gravel)*.068;
  col*=1.-scar*.36;
  col*=1.-.11*(1.-border)*groove*(.49+.5*wear);
  dn=(texture(asphalt_n,streetUV).rg*2.-1.)*.63+(texture(asphalt_n,q*.86).rg*2.-1.)*fine*.42;
  dn*=.72+.35*grime;
  rough=clamp(.722+.081*border+.084*grime-.134*groove+.054*aggregate-.06*old,.51,.935);
  SPECULAR=.338+.084*old;
  if(kind==13.){
   vec3 paint=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
   float chips=noise2(q*31.4+.147*noise2(q*12.7));
   float scuff=.34*grime+.26*wear+.32*chips+grain.r*.68-.097*groove;
   float attrition=smoothstep(.143,.34,scuff)*(1.-scar*.49);
   paint*=.782+.145*chips+.094*grime;
   paint*=mix(vec3(1.),vec3(.86,.756,.599),border*.48);
   col=mix(col,paint*vec3(.86,.847,.802),mix(.89,attrition*.84+.10,fine));
   rough=.61+.15*grime;
  }
 }else if(kind==3.){
  // Orient mortar with each actual building, including the skewed lakeshore.
  bool court=rough>1.5;
  float pattern=round(rough);
  if(court){
   float c=cos(metal), s=sin(metal);
   q=mat2(vec2(c,s),vec2(-s,c))*q;
   rough=.81; metal=0.;
  }
  vec3 a=texture(t_stone,q*.237).rgb;
  float baked=step(col.g*1.5,col.r);
  vec2 g=q/mix(vec2(1.17,.59),vec2(.39,.196),baked);
  if(court){
   g=q/(pattern==2.?vec2(.88,.88):(pattern==3.?vec2(.31,.155):vec2(.67,.34)));
   baked=pattern==3.?1.:0.;
  }
  // Measure the footprint before staggering courses. A half-brick offset
  // between rows must not count as a change in screen-space scale.
  vec2 footprint=fwidth(g);
  float resolved=court ? 1.-smoothstep(.075,.54,max(footprint.x,footprint.y)) : 1.;
  if(court && pattern==5.){
   g=q/vec2(.46,.23);
   baked=1.;
   footprint=fwidth(g);
   resolved=1.-smoothstep(.10,.60,max(footprint.x,footprint.y));
  }
  if(!court || baked>.5)g.x+=.5*mod(floor(g.y),2.);
  vec2 u=fract(g);
  vec2 v=min(u,1.-u);
  float seam=min(v.x,v.y*.7);
  float edge=smoothstep(.002,.012+fwidth(seam)*.8,seam);
  edge=mix(.951,edge,resolved);
  float cell=mix(.5,h(floor(g)),resolved);
  if(court && pattern==5.){
   col*=vec3(.81,.89,.96)*(.92+.16*cell);
   edge*=mix(1.,smoothstep(.002,.025,seam),resolved);
  }
  vec2 fe=sign(.5-u)*(1.-smoothstep(vec2(.002),vec2(.016),v));
  col=col*(.53+a*1.52)*(.88+cell*.19)*(.86+.25*noise2(w*.26))*mix(.61,1.,edge);
  dn=(texture(slabs_n,q*.237).rg*2.-1.)*.77+fe*.16*fine*resolved;
  // Weathering settles into chamfers. Fine sand breaks up the mirror sheen.
  float wash=noise2(q*.64+vec2(.18*cell));
  float sand=texture(t_stone,q.yx*.841+cell*.29).g;
  float patina=(1.-smoothstep(.0,.075,seam))*fine*resolved;
  col*=mix(vec3(.915,.923,.942),vec3(1.104,1.056,.98),wash);
  col*=1.+fine*(sand-.32)*.38-.21*patina*(1.-wash);
  rough=clamp(.656+cell*.127+.081*sand-.071*wash+.11*patina,.56,.923);
  // Unglazed brick soaks up water sooner than the pale granite inlays.
  // Keep joints dark even as the tops of the pavers catch the sky.
  if(court)porosity=clamp(.12+.32*baked+.22*patina+.16*cell,.0,.84);
  SPECULAR=.295;
 }else if(kind==4.){
  vec2 brickUV=q*vec2(.417,.423);
  vec3 a=texture(t_brick,brickUV).rgb;
  col*=(.457+a.r*1.89)*(.83+.235*noise2(q*.243));
  float streak=noise2(q*vec2(3.17,.173)+noise2(q*.53)*.49);
  float dust=smoothstep(.06,1.83,relative_y+.38*streak);
  float clay=noise2(q*vec2(.573,.118));
  col*=mix(vec3(.875,.942,1.042),vec3(1.04,1.067,.994),clay);
  col*=.72+.20*dust+.137*streak;
  col+=vec3(.026,.022,.018)*smoothstep(.59,.98,streak)*(1.-.75*dust);
  dn=(texture(brick_n,brickUV).rg*2.-1.)*.9;
  rough=.773+.096*noise2(q*.49);
 }else if(kind==5.){
  vec3 dir=normalize(CAMERA_POSITION_WORLD-wp);
  vec2 panel_size=max(UV,vec2(.4));
  vec2 panes=max(vec2(1.),round(panel_size/vec2(2.95,3.25)));
  vec2 p=UV2*panes;
  vec2 pane=fract(p);
  vec2 span=panel_size/panes;
  vec2 center=q-vec2(1.,-1.)*(pane-.5)*span;
  float seed=h(floor(center*3.));
  vec2 border=min(pane,1.-pane)*span;
  float glass_edge=min(border.x,border.y);
  float edge=1.-smoothstep(.014,.044+min(fwidth(glass_edge),.08),glass_edge);
  float cosA=max(abs(dot(n,dir)),.14);
  vec2 offset=vec2(dot(dir,ax),dot(dir,-ay))/cosA;
  vec2 inner=pane-offset*.135/span;
  float shades=smoothstep(.28,.78,seed);
  float height=mix(.72,.30,shades)+.078*sin(27.*seed);
  float blinds=smoothstep(height-.015,height+.016,inner.y)*step(.272,seed);
  float slats=sin(inner.y*span.y*103.)*.25*(1.-smoothstep(.8,1.68,fwidth(inner.y)*span.y*103.));
  float drape=.27*step(inner.x,.13+.15*seed)*smoothstep(.5,.86,seed);
  float folds=sin(inner.x*span.x*45.);
  float lamp=smoothstep(.969,.995,seed)*smoothstep(.22,.28,inner.x)*(1.-smoothstep(.72,.79,inner.x));
  lamp*=smoothstep(.72,.77,inner.y)*(1.-smoothstep(.80,.83,inner.y));
  float deflection=.007*(pane.x-.51)+.012*(seed-.5)+.002*sin(folds);
  vec3 reflected=reflect(-dir,normalize(n+ax*deflection+ay*.005*sin(PI*pane.y)));
  vec3 sky=min(evening(reflected,3.84),vec3(3.8));
  float canopy=noise2(vec2(q.x*.21,relative_y*.17))*.10+noise2(q*1.71)*.044;
  float horizon=smoothstep(.003+canopy,.124+canopy,reflected.y);
  vec3 outdoors=mix(vec3(.025,.047,.031)*(.84+1.2*canopy),sky*.643,horizon);
  outdoors=from_campus(reflected,wp,outdoors,1.1+.48*seed+smoothstep(12.,64.,dist));
  // Recessed room box. Its ceiling, side reveals and a few lit windows
  // move relative to the mullions as the observer walks past.
  vec2 stop_at=mix(1.-pane,pane,step(vec2(0.),offset))*span/max(abs(offset),vec2(.001));
  float depth=min(min(stop_at.x,stop_at.y),3.45);
  vec2 rear=pane-offset*depth/span;
  float ceiling=step(stop_at.y,stop_at.x)*step(.99,rear.y);
  float plaster=step(3.44,depth)*.64+ceiling*.73+step(stop_at.x,stop_at.y)*.23;
  float pendant=ceiling*(1.-smoothstep(.11,.165,abs(rear.x-.51)))*(1.-smoothstep(.09,.28,abs(depth-1.65)));
  float occupied=campus_air.z*(1.-campus_local.w*(.61+.19*seed))+.24*campus_air.x;
  float light_on=smoothstep(.846,.907,seed+.32*occupied)*smoothstep(.51,2.65,relative_y);
  light_on*=.36+1.64*occupied;
  vec3 lamp_ink=mix(vec3(1.,.499,.183),vec3(1.,.799,.509),fract(seed*11.173));
  float ceiling_radiance=.047+.259*plaster+.11*rear.y+pendant*1.84;
  vec3 interior=lamp_ink*(ceiling_radiance*light_on*(1.-blinds*.739));
  float f=.39+.51*pow(1.-cosA,3.);
  f*=1.-.355*light_on;
  f*=.98+.07*noise2(q*2.6);
  vec3 room=vec3(.007,.012,.014)+vec3(.08,.072,.055)*(blinds*(.93+slats)+drape*(1.2+.38*folds));
  col=mix(col*(.20+seed*.16)+room*.62,vec3(.053,.061,.073),edge*.81);
  float spotting=noise2(q*vec2(8.6,.59));
  float runoff=smoothstep(.7,.96,spotting)*(1.-smoothstep(.01,.26,glass_edge))*fine;
  metal=.327;rough=mix(.175+.054*seed+.13*runoff,.36,edge);
  EMISSION=(outdoors*f*vec3(.716,.864,1.01)+room*.38+interior+vec3(1.,.74,.43)*lamp*.325)*(1.-.93*edge);
  dn=vec2(deflection,.0035*sin(TAU*pane.y));
 }else if(kind==31.){
  if(campus_season.w>.48)discard;
  col*=mix(vec3(1.),vec3(.82,.48,.22),campus_season.z);
  rough=.88;
 }else if(kind==7.){
  col*=1.18*mix(.53,1.39,noise2(w*9.4+relative_y*13.2));
  if(w.x< -170. && w.x> -290. && w.y< -925. && w.y> -1155.){
   vec2 shrubs=w*1.42+vec2(.91,1.14)*relative_y;
   vec3 leaves=texture(t_grass,shrubs).rgb;
   // Small clusters of dark and light leaves break the smooth masses.
   float buds=noise2(w*31.+vec2(-16.,21.)*relative_y);
   float cluster=smoothstep(.31,.74,.64*buds+.36*noise2(shrubs*7.3));
   col*=vec3(.79,.92,.85)*(.65+1.72*leaves.g)*mix(1.,.64+.68*cluster,fine);
   occ=mix(occ,1.,.37);
   detail=cluster*.46;
   dn=(texture(leaf_n,shrubs).rg*2.-1.)*.69*fine;
  }
  rough=.8;occ*=.88;
 }else if(kind==8.){
  vec3 t=texture(t_stone,q*.48).rgb;
  col=mix(vec3(.54,.014,.012),col*(.62+t.r),texture(inscription,UV2).r);
  rough=.58;detail=t.r;
 }else if(kind==9. || kind==10.){
  col=flag_print(UV2,kind);
  float width=kind==9.?3.8:3.18;
  vec2 fabric=UV2*vec2(width,width*2./3.);
  float edge=min(width-fabric.x,min(fabric.y,width*2./3.-fabric.y));
  float rim=min(edge,fabric.x-.025);
  float footprint=max(.0003,length(fwidth(fabric))*.46);
  float hem=1.-smoothstep(.022-footprint,.022+footprint,rim);
  float thread=1.-smoothstep(.00083,.00125+footprint,min(abs(rim-.006),abs(rim-.017)));
  thread*=1.-smoothstep(.002,.008,footprint);
  thread*=.61+.39*sin((fabric.x+fabric.y)*768.);
  // Filter weave and seam relief out once they project below a pixel.
  vec2 yarn=fabric*vec2(553.,407.);
  vec2 resolved=1.-smoothstep(vec2(.14),vec2(.48),fwidth(yarn));
  vec2 weave=resolved*sin(TAU*yarn);
  float fleck=(h(floor(fabric*485.))-.5)*(1.-smoothstep(.001,.003,footprint));
  float glint=dot(weave,vec2(.049,.077))+fleck*.093;
  col*=1.-.163*hem+.315*thread+glint;
  rough=.454+.079*hem-.046*thread+.066*weave.x;
  metal=0.;
  vec3 eye=normalize(CAMERA_POSITION_WORLD-wp);
  vec3 sun=normalize(campus_sun.xyz);
  float facing=clamp(dot(n,eye),0.,1.);
  float gleam=pow(1.-facing,2.3);
  float transmission=max(0.,-dot(n,sun))*(1.-.73*hem);
  vec3 salt=vec3(1.,.831,.729);
  vec3 tint=mix(col,sqrt(max(col,vec3(.0))),.31);
  EMISSION=col*.078+tint*salt*(.282*transmission+.105*gleam);
  EMISSION+=salt*(.033+.053*max(dot(n,sun),0.))*gleam;
  // A second, wider lobe follows the long yarns. A separate cloth
  // response keeps the direct specular from washing out the lettering.
  vec3 half_vec=normalize(eye+sun);
  float broad=max(dot(n,half_vec),.0);
  float fiber=pow(broad,19.)*exp(-8.*pow(abs(half_vec.y-n.y),2.));
  EMISSION+=(tint*.18+vec3(.064,.04,.032))*salt*fiber;
  EMISSION+=col*.09*(.5+.5*dot(n,vec3(-.59,-.68,.42)));
  // The second layer relays a diffuse share of the incident light into
  // the folds. This softens abrupt self-shadow edges on an opaque pass.
  float wrapped=clamp(.28+.72*dot(n,sun),0.,1.);
  EMISSION+=col*salt*(.051+.321*wrapped)*(1.-.35*hem);
  col*=.67+.056*hem;
  dn=.055*weave;
  detail=glint*.38+hem*.042+thread*.061;
 }else if(kind==11.){
  col=vec3(.48,.69,.72);rough=.08;metal=.36;EMISSION=vec3(.35,.46,.50)*(.36+.32*sin(relative_y*19.-TIME*8.));
 }else if(kind==29.){
  // The inscribed field is a single boulder. Sample inside a slab,
  // excluding its joints, on continuous object-scale coordinates.
  vec2 stone=vec2(dot(w,vec2(.949,-.315)),-relative_y);
  vec2 uv=.032+.438*fract(stone*.47+vec2(.63,.32));
  vec2 du=dFdx(stone)*.205,dv=dFdy(stone)*.205;
  float chips=textureGrad(granite_albedo,uv,du,dv).g;
  vec3 vein=texture(plaster_albedo,(wp.xy+wp.z*.44)*.66).rgb;
  col*=(.696+1.82*chips+vein*.38)*mix(vec3(.48,.475,.39),vec3(1.),smoothstep(.0,.55,relative_y));
  dn=(textureGrad(granite_relief,uv,du,dv).rg*2.-1.)*.42;
  rough=.72+.12*chips;
 }else if(kind==25. || kind==26.){
  bool cement=kind==26.;
  vec2 uv=q*(cement?.32:.57);
  vec3 stone=cement?texture(cement_albedo,uv).rgb:texture(plaster_albedo,uv).rgb;
  vec2 relief=cement?texture(cement_relief,uv).rg:texture(plaster_relief,uv).rg;
  float wear=cement?texture(cement_wear,uv).r:texture(plaster_wear,uv).r;
  float pores=dot(stone,vec3(.28,.56,.16))-(cement?.171:.249);
  float streak=noise2(q*vec2(2.24,.15)+pores);
  float wet=1.-smoothstep(.04,1.15,relative_y+streak*.36);
  float shade_band=.88+.21*streak;
  col*=(1.+clamp(pores*1.56,-.43,.44))*shade_band*mix(vec3(1.),vec3(.69,.66,.55),wet);
  dn=(relief-.5)*(.43+.58*fine);
  rough=clamp(.49+.41*wear+.045*streak-.12*wet,.51,.94);
 }else if(kind==12.){
  // The two granite courses in the scan carry their own grout,
  // chamfers, roughness and fine normal detail.
  vec2 uv=q/vec2(2.46,1.50)+.317;
  vec3 pixels=texture(granite_albedo,uv).rgb;
  float tile=h(floor(uv*2.));
  float fleck=dot(pixels,vec3(.32,.56,.12))-.108;
  float streak=noise2(vec2(q.x*2.96,q.y*.16));
  float weather=noise2(vec2(q.x*1.48+streak*.29,q.y*.123));
  float runoff=smoothstep(.53,.94,weather)*(1.-smoothstep(.1,3.1,relative_y));
  col*=(1.+clamp(fleck*1.71,-.34,.52))*(.957+.084*tile)*(.93+.122*streak);
  col*=vec3(.924,.952,.986)+vec3(.096,.062,.034)*weather;
  col*=(1.-.224*runoff)*(.78+.22*smoothstep(.04,1.62,relative_y+.24*streak));
  dn=(texture(granite_relief,uv).rg*2.-1.)*(.38+.26*fine);
  rough=clamp(.36+texture(granite_wear,uv).r*.51+.04*tile-.08*runoff,.42,.92);
 }else if(kind==27.){
  vec2 uv=q.yx*vec2(.38,.53);
  float ring=texture(wood_albedo,uv).r;
  col*=.79+ring*1.81;
  dn=(texture(wood_relief,uv).gr*2.-1.)*.45;
  rough=.38+.45*texture(wood_wear,uv).r;
 }else if(kind==15.){
  float dust=noise2(q*1.71);
  col*=.81+.22*dust;rough=.39+dust*.16;
 }else if(kind==16.){
  rough=.32;metal=.36;EMISSION=col*.172;
 }else if(kind==17.){
  float grain=noise2(vec2(q.x*31.,q.y*.42));
  col*=.77+.42*grain;rough=.41+.15*grain;

 }else if(kind==18.){
  // Weathered granite with a band of wet stone around the lake waterline.
  vec3 weights=pow(abs(n),vec3(3.));
  weights/=max(.001,dot(weights,vec3(1.)));
  vec3 slab=texture(t_stone,wp.yz*.68).rgb*weights.x+
            texture(t_stone,wp.xz*.68).rgb*weights.y+
            texture(t_stone,wp.xy*.68).rgb*weights.z;
  float grains=texture(t_road,(wp.xz+relative_y*vec2(.4,.9))*.95).r;
  float scale=noise2(w*3.3+relative_y);
  float wet=1.-smoothstep(.137,.246,relative_y+.038*scale);
  float moss=smoothstep(.48,.78,scale)*(.45+.55*max(n.y,0.));
  col=vec3(.22,.198,.168)*(.39+slab*1.28+grains*.97);
  col=mix(col,col*vec3(.44,.695,.27),moss)*(1.-.57*wet);
  rough=.806-.428*wet;
  detail=grains*.681+slab.r;
 }else if(kind==0. && rough>.96 && abs(relative_y-.131)<.01 &&
          w.x< -170. && w.x> -290. && w.y< -925. && w.y> -1155.){
  // Raised topsoil. Patchy ground cover grows between the two outer rows.
  vec2 soil=w*1.62;
  float cover=smoothstep(.31,.65,noise2(w*1.7)+.16*noise2(w*7.));
  float chips=texture(t_grass,soil).g;
  col=mix(col,vec3(.050,.084,.021)*(1.+campus_season.z*vec3(.7,-.32,-.4)),cover);
  col*=.44+2.34*chips;
  dn=(texture(leaf_n,soil).rg-.5)*.91*fine;
 }else if(kind==19.){
  col=vec3(.138,.076,.042)*(.429+texture(t_grass,w*.79).g*2.67);
  dn=texture(leaf_n,w*.79).rg-.5;
  rough=.82;
 }else if(kind==20. || kind==21.){
  vec3 view=normalize(wp-CAMERA_POSITION_WORLD);
  vec3 reflected=reflect(view,n);
  float rim=pow(max(0.,1.-abs(dot(n,view))),3.);
  vec3 sky=evening(reflected,3.1);
  vec3 surroundings=from_campus(reflected,wp,sky*.54,1.65);
  float glass=step(20.5,kind);
  col*=mix(.91,.42,glass)*(.50+.50*smoothstep(.16,.74,relative_y));
  metal=.36+.32*glass;rough=.26-.117*glass;
  EMISSION=surroundings*(.059+.287*glass+.29*rim);
 }else if(kind==14.){
  // Pearl diffusers are warmest in the shaded base of each luminaire.
  EMISSION=col*vec3(1.,.623,.28)*(.18+campus_air.z*3.91)*(.87+.46*(1.-n.y));
 }
 if(kind==11. && campus_season.w>.2) discard;
 if(bed>1.5 && campus_season.w>.63)discard;
 if(bed>.5){
  float sprig=noise2(w*24.);
  col*=.65+.55*sprig;
  detail+=.31*sprig;
  col=mix(col,vec3(.125,.092,.043),campus_season.w);
 }
 if(kind==9. || kind==10. || kind==30.)EMISSION*=.09+.91*campus_sun.w;
 if(kind!=5. && kind!=9. && kind!=10. && kind!=11.){
  float ao=texture(shade,(vec2(w.x,-w.y)+vec2(1792,256))/vec2(3072.,2048.)).r;
  occ*=1.-ao*.43*(1.-smoothstep(.1,7.,relative_y));occ*=.84+.16*smoothstep(.04,1.,relative_y);
 }
 if(kind==1. || kind==7.){
  col*=vec3(1.)+campus_season.z*vec3(.71,-.17,-.36)+campus_season.x*vec3(.07,.07,-.12);
 }
 bool pavement=kind==2. || kind==13.;
 bool fabric=kind==9. || kind==10.;
 if(campus_local.x>.001 && !fabric){
  float wet=campus_local.x;
  float pool=0.;
  if(n.y>.65){
   float patches=.73*noise2(w*.47+.29*noise2(w*1.66))+.21*noise2(w*1.68)+.06*noise2(w*6.);
   pool=smoothstep(.479+.136*(1.-wet),.659+.132*(1.-wet),patches)*sqrt(wet);
   pool*=1.-porosity*.58;
   float drops=(1.-smoothstep(4.,21.,dist))*campus_air.x;
   vec2 ripple=vec2(0.);
   if(drops>.0)ripple=rings20(w*3.35,TIME)+rings20(w.yx*4.12+6.37,TIME*1.19).yx;
   dn=dn*(1.-.93*pool)+ripple*drops*(.08+.24*pool);
  }
  rough=mix(rough,kind==5.?.16:mix(.396,.119,pool),wet*(.51+.49*max(0.,n.y)));
  col*=mix(vec3(1.),vec3(.49,.556,.603),wet*(.35+.65*max(0.,n.y)));
  metal=mix(metal,.28,pool);
  // A thin street film at grazing angles, including reflections cut off by
  // the screen edge. Keep the warm lamp response in the direct light pass.
  if(pavement || porosity>.0){
   float glance=1.-clamp(abs(dot(VIEW,NORMAL)),.0,1.);
   vec3 film=mix(vec3(.053,.086,.151),vec3(.31,.39,.51),campus_sky.z);
   vec3 ray=reflect(-normalize(CAMERA_POSITION_WORLD-wp),vec3(0.,1.,0.));
   if(pool>.005) film=mix(film,evening(ray,3.45),smoothstep(.02,.72,pool)*.62);
   float reflectance=porosity>.0 ? .52*(1.-porosity) : 1.;
   EMISSION+=film*(.13+.34*pool)*wet*pow(glance,4.5)*reflectance;
  }
 }
 if(campus_season.w>.001 && !pavement && !fabric && kind!=5. && kind!=14.){
  float dust=noise2(w*1.72+.14*relative_y);
  float cover=smoothstep(.31,.76,n.y+.29*(dust-.5));
  if(kind==30. || kind==7.){
   float spray=.54*dust+.46*noise2(w*4.57+relative_y*1.6);
   cover=max(cover*.32,smoothstep(.49,.76,spray+.16*abs(n.y))*.87);
  }
  if(kind==3.)cover*=.74+.26*smoothstep(.22,.64,dust);
  if(relative_y<.6 && col.g>1.13*col.r && col.b<col.g*.84)cover=max(cover,.58+.2*dust);
  cover*=campus_season.w;
  col=mix(col,powder20(w,dust),cover);
  dn*=1.-.82*cover;
  metal*=1.-cover;
  rough=mix(rough,.874,cover);
 }
 NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(ax*dn.x+ay*dn.y));
 if(relative_y<1.9 && kind!=5.){
  float canopy=texture(crown,campus(w)).r;
  col*=1.-canopy*(.85-.47*campus_season.w)*(1.-smoothstep(.68,1.95,relative_y));
 }
 vec2 grad=clamp(vec2(dFdx(detail),dFdy(detail)),vec2(-.11),vec2(.11));
 NORMAL=normalize(NORMAL+vec3(grad.x,-grad.y,0)*1.31*(1.-smoothstep(4.,28.,dist)));
 ALBEDO=col*mix(occ,1.,.4)*cloud_light(wp);
 if(campus_season.w>.02 && n.y>.56 && !pavement && !fabric && dist<24.){
  float crystals=smoothstep(.971,1.,salt20(floor(w*122.)));
  float twinkle=pow(max(.0,dot(normalize(CAMERA_POSITION_WORLD-wp),normalize(vec3(.3,.86,.1)+.51*sin(wp*94.)))),31.);
  EMISSION+=vec3(.64,.94,1.)*crystals*twinkle*campus_local.y*campus_season.w*(1.-smoothstep(3.,14.,dist))*.97;
 }
 AO=occ;ROUGHNESS=rough;METALLIC=metal;
 SPECULAR=(kind==9. || kind==10.) ? .241 : .5;
}
