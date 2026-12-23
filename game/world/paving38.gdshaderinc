// Analytic coverage of a mortar strip centred on the nearest joint. All
// dimensions are metres. Averaging at a distance keeps the paving stable.
vec2 joint38(vec2 d,vec2 pixel,float half_width){
 vec2 a=clamp((half_width-d)/pixel+.5,vec2(0.),vec2(1.));
 vec2 b=clamp((-half_width-d)/pixel+.5,vec2(0.),vec2(1.));
 return a-b;
}

void road38(vec2 p,float fine,bool marking,inout vec3 col,out vec2 dn,out float rough,out float drainage){
 vec3 pigment=col;
 // Different scales and bearings break up the tyre marks baked into the
 // scan. Drive the grain and normals from the same texture coordinates.
 mat2 turn=mat2(vec2(.8,.6),vec2(-.6,.8));
 vec2 field_uv=p*.139;
 vec2 repair_uv=turn*p*.226+vec2(.49,.68);
 vec2 stone_uv=turn*p*.856+vec2(.31,.79);
 vec3 field=texture(t_road,field_uv).rgb;
 vec3 repair=texture(t_road,repair_uv).rgb;
 vec3 stone=texture(t_road,stone_uv).rgb;
 // Remove the low-frequency tread pattern from the fine aggregate.
 float pebble=stone.g-texture(t_road,stone_uv,2.65).g;
 float grit=clamp(pebble*4.2,-.38,.62);
 float mottling=noise2(p*2.41);
 float age=noise2(p*.347+.139*mottling);
 float mix_scan=.21+.59*smoothstep(.22,.79,age);
 vec3 base=mix(field,repair,mix_scan);
 // survey.a stores the road distance transform, 27 steps per metre.
 float setback=textureLod(survey,campus(p),0.).a*(255./27.);
 float shoulder=1.-smoothstep(.49,1.46,setback+.29*(mottling-.5));
 float band=abs(fract((setback+.09*age)*.625+.11)-.5);
 float rut=(1.-smoothstep(.035,.32,band))*smoothstep(.58,1.73,setback);
 float fines=shoulder*(.43+.57*age);
 float crack=noise2(p*.437+.117*mottling+.087*noise2(p*10.2));
 float gap=abs(crack-.47);
 float px=max(fwidth(crack),.001);
 float fissure=clamp((.003-gap)/px+.5,.0,1.)*min(1.,.006/px)*smoothstep(.35,.74,age)*fine;
 col=(base*.71+vec3(.038,.039,.046)+vec3(pebble*.166))*(.74+.29*age+.18*mottling);
 col*=mix(vec3(.785,.869,.946),vec3(1.092,1.035,.95),age);
 col*=mix(vec3(1.),vec3(1.34,1.177,.908),fines);
 col*=1.+.18*grit*fine-.102*rut-.44*fissure;
 vec2 macro_n=(texture(asphalt_n,field_uv).rg*2.-1.)*vec2(1.,-1.);
 vec2 grain_n=(texture(asphalt_n,stone_uv).rg*2.-1.)*vec2(1.,-1.);
 dn=(macro_n*1.12+transpose(turn)*grain_n*(2.8*fine))*(1.07-.32*rut);
 rough=clamp(.731+.085*fines+.11*mottling-.13*rut-.077*grit-.082*age,.49,.95);
 drainage=.072*fines+.04*rut+.024*(age-.5)-.041*grit;
 if(marking){
  // The same bitumen continues below scuffs in the thermoplastic paint.
  float chips=noise2(p*31.4+.147*noise2(p*12.7));
  float fraction=.34*mottling+.26*age+.32*chips+stone.r*.68-.11*rut;
  float paint=mix(.895,.1+.84*smoothstep(.136,.34,fraction)*(1.-.52*fissure),fine);
  vec3 stripe=pigment;
  stripe*=vec3(.86,.847,.802)*(.782+.145*chips+.094*mottling);
  stripe*=mix(vec3(1.),vec3(.86,.756,.599),shoulder*.48);
  col=mix(col,stripe,paint);
  rough=mix(rough,.58+.13*mottling,paint);
  dn*=1.-.43*paint;
 }
}

void pavers38(vec2 q,float fine,inout vec3 col,out vec2 dn,inout float rough,inout float metal,out float porosity){
 // Court bearings are stored in the mesh. Rotate the normal back after
 // working in the local frame, including on the skewed lakeside courts.
 bool court=rough>1.5;
 float pattern=round(rough);
 float angle=court?metal:0.;
 mat2 course=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
 vec2 local=course*q;
 bool small=court?(pattern==3. || pattern==5.):(col.r>=1.5*col.g);
 vec2 block=small?vec2(.39,.196):vec2(1.17,.59);
 if(court){
  block=pattern==2.?vec2(.88,.88):(pattern==3.?vec2(.31,.155):(pattern==5.?vec2(.46,.23):vec2(.67,.34)));
  if(pattern==5.)col*=vec3(.81,.89,.96);
  metal=0.;
 }
 // Measure screen-space scale before the half-brick offsets and per-slab
 // UV shifts. Sampling the discontinuity would brighten entire courses.
 vec2 pixel=max(fwidth(local),vec2(.00015));
 vec2 coverage=pixel/block;
 float resolved=1.-smoothstep(.214,.79,max(coverage.x,coverage.y));
 vec2 g=local/block;
 if(!court || small)g.x+=.5*mod(floor(g.y),2.);
 vec2 cell=floor(g);
 vec2 seed=vec2(h(cell),h(cell+vec2(43.73,18.29)));
 vec2 offset=(fract(g)-.5)*block;
 vec2 dist=.5*block-abs(offset);
 float half_joint=small?.0034:.0049;
 vec2 line=joint38(dist,pixel,half_joint);
 float mortar=mix(2.*half_joint*(1./block.x+1./block.y),max(line.x,line.y),resolved);
 vec2 bevel=joint38(dist,pixel,half_joint+.0056)-line;
 float rim=max(bevel.x,bevel.y)*resolved;
 float patina=(1.-smoothstep(half_joint,.029,min(dist.x,dist.y)))*resolved;
 // The 2048 px scan contains a six-by-six grid of slabs. Restrict each
 // paver to the centre of one slab to avoid double, misaligned joints.
 float scale=min(.38,.125/block.x);
 vec2 uv=(floor(seed*6.)+.5)/6.+offset*scale;
 vec2 dx=dFdx(local)*scale,dy=dFdy(local)*scale;
 vec3 stone=textureGrad(t_stone,uv,dx,dy).rgb;
 vec2 relief=textureGrad(slabs_n,uv,dx,dy).rg*2.-1.;
 stone=mix(vec3(.25,.207,.167),stone,resolved);
 float fleck=texture(t_road,local*1.164).g-.13;
 float wash=noise2(local*.64+.18*noise2(local*.19));
 float tint=(seed.x-.5)*resolved;
 float rust=(seed.y-.5)*resolved;
 col*=(.54+1.57*stone)*(.92+.273*tint+.261*(wash-.5));
 col*=vec3(1.+.108*rust,1.+.036*rust,1.-.127*rust);
 col*=1.+.72*fleck*fine+.124*rim-.239*patina*(1.-wash);
 col=mix(col,col*vec3(.404,.423,.449),mortar);
 vec2 slope=sign(offset)*bevel*(.29*resolved*fine);
 dn=transpose(course)*(slope+relief*vec2(1.,-1.)*(.53+.72*fine));
 rough=clamp(.718+.138*tint-.11*wash+.047*rust+.12*patina+.063*mortar-.23*fleck,.5,.943);
 // Red fired clay absorbs rain faster than flamed granite. Packed sand
 // stays matte within a joint even after the slab above it catches light.
 float clay=smoothstep(1.23,1.65,col.r/max(.001,col.g));
 porosity=clamp(.183+.35*clay+.12*tint+.27*patina+.278*mortar,.07,.94);
}

void kerb38(vec2 uv,vec2 q,bool top,float fine,inout vec3 col,out vec2 dn,out float rough,out float porosity){
 // U advances one unit per cut stone. V is the distance from the lip,
 // measured across the cap or down the riser before fitting the grade.
 vec2 metric=uv*vec2(.9,1.);
 vec2 pixel=max(fwidth(metric),vec2(.00015));
 vec2 dist=vec2(.45-.9*abs(fract(uv.x)-.5),uv.y);
 float resolved=1.-smoothstep(.081,.35,pixel.x);
 float seam=joint38(dist,pixel,.005).x*resolved;
 float lip=joint38(dist,pixel,.011).y;
 float rim=joint38(dist,pixel,.011).x*resolved-seam;
 float index=mod(floor(uv.x),64.);
 float unit=h(vec2(index,11.23))-.5;
 // Sample one of the granite scan's 3 x 2 slabs. Fold the same stone
 // around the lip, so the cap and riser share flecks along the corner.
 vec2 key=(vec2(mod(index,3.),mod(index,2.))+.5)/vec2(3.,2.);
 vec2 scale=vec2(.292,top?.324:-.324);
 key+=(vec2(fract(uv.x),uv.y)-vec2(.5,.0))*scale;
 key.y+=.264*unit;
 vec2 dx=dFdx(uv)*scale,dy=dFdy(uv)*scale;
 vec3 grains=textureGrad(granite_albedo,key,dx,dy).rgb;
 grains+=.35*fine*(texture(t_road,q*1.15).g-.13);
 float stains=noise2(q*1.8);
 float foot=top?smoothstep(.13,.164,uv.y):smoothstep(.028,.151,uv.y);
 col*=(.667+grains*2.14)*(.848+.233*unit*resolved+.23*(stains-.5));
 col*=mix(vec3(1.),vec3(.665,.58,.471),foot*(.61+.39*stains));
 col*=1.-.66*seam+.103*rim+.076*lip;
 // Reconstruct the in-plane gradient of distance to the lip. Its
 // direction changes along every bend and points down the vertical side.
 vec2 a=dFdx(q),b=dFdy(q);
 float det=a.x*b.y-a.y*b.x;
 mat2 inverse_frame=mat2(vec2(b.y,-b.x),vec2(-a.y,a.x));
 inverse_frame*=sign(det)/max(abs(det),.0000001);
 vec2 along=inverse_frame*vec2(dFdx(metric.x),dFdy(metric.x));
 vec2 across=inverse_frame*vec2(dFdx(metric.y),dFdy(metric.y));
 vec2 relief=textureGrad(granite_relief,key,dx,dy).rg*2.-1.;
 vec2 slope=relief*vec2(1.,top?-1.:1.)*.77;
 slope.x+=.31*sign(fract(uv.x)-.5)*rim*fine;
 slope.y-=.62*lip*fine;
 dn=along/max(1.,length(along))*slope.x+across/max(1.,length(across))*slope.y;
 rough=clamp(.642+.092*unit+.11*seam+.085*foot-.14*grains.g,.46,.91);
 porosity=top?.23+.37*seam:.64;
}
