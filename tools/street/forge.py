"""Original JLU campus rolling stock & park bench. Local -Z forward, meters.
Run with Python, Pillow, qrcode and NumPy. Invoke stage/bake.gd with Godot after."""
from math import *
import numpy as np, qrcode, struct, random, os
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
random.seed(773);rng=np.random.default_rng(773)
P=Path(__file__).resolve().parent
sz=1024
rgb=Image.new("RGB",(sz,sz),'#121b1e');orm=Image.new("RGB",(sz,sz),(255,148,0))
def swatch(col,rough,metal):
 i=len(palette);x,y=i%8*128,i//8*96
 rgb.paste(col,(x,y,x+128,y+96));orm.paste((255,int(255*rough),int(255*metal)),(x,y,x+128,y+96))
 a=(x+6,y+6,x+122,y+90);palette.append(a);return a
palette=[]
Y=swatch('#ffcf07',.30,.31);L=swatch('#ffe361',.29,.15);A=swatch('#da8407',.35,.3);B=swatch('#161e23',.34,.53)
D=swatch('#0c1113',.76,.02);C=swatch('#36434a',.38,.45);S=swatch('#bcc3c3',.25,.74);J=swatch('#f5f6ed',.26,.16)
R=swatch('#df281e',.25,.16);O=swatch('#fc9321',.26,.19);F=swatch('#2b3033',.65,.08);H=swatch('#687178',.29,.73)
BR=swatch('#d9a55a',.34,.44);TE=swatch('#736452',.64,.09);GR=swatch('#0ba874',.25,.05);MA=swatch('#24272a',.50,.19)
# Dimensions tuned for rear lock ID, handlebar QR, down tube and head basket.
def font(p,n):
 # Only rasterized text ships with the in-game asset.
 directory=Path(os.environ.get('JLU_FONTS','/System/Library/Fonts/Supplemental'))
 win=Path(os.environ.get('WINDIR','C:/Windows'))/'Fonts'
 aliases={'Arial Black.ttf':'ariblk.ttf','Arial Bold Italic.ttf':'arialbi.ttf','Courier New Bold.ttf':'courbd.ttf','Arial Bold.ttf':'arialbd.ttf'}
 for path in [directory/p, directory/aliases[p], win/aliases[p]]:
  if path.is_file():return ImageFont.truetype(str(path),n)
 raise FileNotFoundError('Set JLU_FONTS to a folder containing '+p+' or '+aliases[p])
bf="Arial Bold.ttf";fat="Arial Black.ttf";it="Arial Bold Italic.ttf";mono="Courier New Bold.ttf"
def mark(y,w,h,background,title,fontname,fill):
 a=Image.new('RGB',(w,h),background);dr=ImageDraw.Draw(a)
 l,b,r,t=dr.textbbox((0,0),title,font=font(fontname,80));im=Image.new("RGB",(r-l+12,t-b+15),background)
 ImageDraw.Draw(im).text((6-l,7-b),title,font=font(fontname,80),fill=fill)
 rgb.paste(im.resize((w,h),Image.Resampling.LANCZOS),(8,y));orm.paste((255,95,70),(8,y,w+8,h+y))
 return (9,y+1,w+7,y+h-1)
LOGO=mark(200,448,76,'#ffcf07','JLU   CAMPUS',it,'#181e20')
ID=mark(289,448,69,'#151d23','JLU   /   0629',mono,'#ffe854')
BIKE=mark(373,440,93,'#ffcf07','JLU  •  GO',fat,'#162226')
qr=qrcode.QRCode(version=1,error_correction=qrcode.constants.ERROR_CORRECT_M,box_size=8,border=4);qr.add_data('JLU:BIKE:0629');qr.make(fit=True)
im=qr.make_image(fill_color='#101414',back_color='#f7f6ef').convert('RGB')
im.save(P/'stage/street/scan.png')
rgb.paste(im,(484,208));QR=(484,208,484+im.width,208+im.height)
orm.paste((255,152,0),(476,201,748,464))
# Cast wood fibers, knotholes and threading. Following growth rings distort
# along the plank rather than repeating on a regular grid.
def noise(w,h):
 return np.array(Image.fromarray(rng.standard_normal((h,w)).astype('f')).resize((1024,544),Image.Resampling.BICUBIC))
y,x=np.indices((544,1024))
flow=y+noise(3,13)*1.6+noise(14,27)*.74+sin(.2)
dark=0
for i in range(10):
 u,v=rng.uniform(0,1023),rng.uniform(0,543);dx=x-u;dy=y-v
 flow+=4*np.exp(-(dx*dx*.00025+dy*dy*.01))*np.sign(dy)
 dist=np.sqrt((dx*.317)**2+dy*dy)
 dark+=np.exp(-.025*dist**2)*(.4+np.sin(dist*2)*.23)
t=.71+.077*np.sin(flow*.34)+.07*np.cos(flow*.22+noise(7,29)*1.47)+.036*np.sin(flow*1.312)
t+=noise(17,168)*.058+noise(161,544)*.043+noise(4,18)*.07+noise(1024,544)*.034-dark
t=np.clip(t,.19,1.1)
pixels=np.stack((t*199+9,t**1.268*129+6,t**1.49*72+9),axis=2)
rgb.paste(Image.fromarray(np.uint8(pixels)),(0,480))
orm.paste(Image.fromarray(np.uint8(np.stack((0*t+255,194-58*t,0*t),axis=2))),(0,480))
WOODS=[(3,483+41*i,1021,521+41*i) for i in range(13)]
rgb.save(P/'paint.png');orm.save(P/'finish.png')
X=np.array((1.,0.,0.));U=np.array((0.,1.,0.));Z=np.array((0.,0.,1.));zero=0.*X
unit=lambda x:x/(np.linalg.norm(x)+1e-11)
def basis(v):
 u=unit(np.cross(v,U if abs(v[1])<.85 else X));return u,np.cross(v,u)
class Mesh:
 def __init__(self,name,origin=(0.,0.,0.)):
  self.n=name;self.o=np.array(origin);self.p=[];self.uv=[];self.f=[];self.nm=[]
 def add(self,points,normals,uv,faces,m):
  i=len(self.p);self.p.extend(points);self.nm.extend(normals);self.f.extend((a+i,b+i,c+i) for a,b,c in faces)
  if m is None:self.uv.extend(uv);return
  x,y,x1,y1=m
  self.uv.extend(((x+s*(x1-x))/sz,(y+t*(y1-y))/sz) for s,t in uv)
 def grid(self,p,n,m,rev=False):
  p=np.array(p);n=np.array(n);l,k,_=p.shape
  f=[]
  for j in range(l-1):
   for i in range(k-1):
    a=j*k+i;b=a+1;c=b+k;d=a+k;f.extend([(a,b,c),(c,d,a)])
  if rev:f=[(a,c,b) for a,b,c in f]
  self.add(p.reshape(-1,3),n.reshape(-1,3),[(i/(k-1),j/(l-1)) for j in range(l) for i in range(k)],f,m)
 def quad(self,pts,m,ns=None):
  a,b,c,d=pts
  if ns is None:ns=[unit(np.cross(b-a,d-a))]*4
  self.add(pts,ns,[(0,1),(1,1),(1,0),(0,0)],[(0,1,2),(0,2,3)],m)
 def decal(self,o,right,up,m):
  o,a,b=np.array(o),np.array(right)*.5,np.array(up)*.5
  self.quad([o-a-b,o+a-b,o+a+b,o-a+b],m)
 def tube(self,a,b,r,m,n=8,r2=None,cap=True):
  a=np.array(a);b=np.array(b);v=unit(b-a);u,w=basis(v);q=r2 if r2!=None else r
  angles=np.linspace(0,tau,n+1)[:,None];D=np.cos(angles)*u+np.sin(angles)*w
  ns=D+(r-q)*v/max(.001,np.linalg.norm(b-a));ns/=np.linalg.norm(ns,axis=1,keepdims=True)
  self.grid([a+r*D,b+q*D],[ns,ns],m)
  if cap:
   for c,s,t,k in [(a,r,-v,-1),(b,q,v,1)]:
    self.add(c+s*D[:n],[t]*n,[(.5+.46*cos(tau*i/n),.5-.46*sin(tau*i/n)) for i in range(n)],[(0,i,i+1) if k==1 else (0,i+1,i) for i in range(1,n-1)],m)
 def pipe(self,pts,r,m,n=8,closed=False,rads=None):
  pts=np.array(pts)
  tang=np.array([unit(pts[(i+1)%len(pts) if closed else min(len(pts)-1,i+1)]-pts[i-1 if closed else max(i-1,0)]) for i in range(len(pts))])
  angles=np.linspace(0,tau,n+1)[:,None];u,w=basis(tang[0]);p=[];nn=[]
  for i,(a,v) in enumerate(zip(pts,tang)):
   w=unit(np.cross(v,u));u=np.cross(w,v);N=np.cos(angles)*u+np.sin(angles)*w
   p.append(a+(rads[i] if rads is not None else r)*N);nn.append(N)
  if closed:p.append(p[0]);nn.append(nn[0])
  self.grid(p,nn,m)
 def bez(self,a,b,c,d,r,m,n=8,k=8):
  a,b,c,d=map(np.array,(a,b,c,d))
  self.pipe([a*(1-t)**3+b*3*t*(1-t)**2+c*3*t*t*(1-t)+d*t**3 for t in np.linspace(0,1,k+1)],r,m,n)
 def box(self,o,dimensions,m,angle=0,bevel=0,axes=None):
  # Oriented, flat panels with a small convex edge treatment.
  d=np.array(dimensions)*.5;C=np.array(o)
  A=np.array(axes if axes is not None else (X,U*cos(angle)+Z*sin(angle),-U*sin(angle)+Z*cos(angle)))
  B=min(bevel,.77*min(d))
  def pt(q):return C+q@A
  def quad(v,n):
   if np.dot(np.cross(v[1]-v[0],v[3]-v[0]),n)<0:v=v[::-1]
   self.quad([pt(i) for i in v],m)
  for a in range(3):
   b=(a+1)%3;c=(a+2)%3
   if b==2:b,c=c,b
   for s in [-1,1]:
    N=np.eye(3)[a]*s
    quad([np.eye(3)[b]*i*(d[b]-B)+np.eye(3)[c]*j*(d[c]-B)+N*d[a] for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]],N)
    if B<=0:continue
    for t in [-1,1]:
     M=np.eye(3)[b]*t
     quad([N*(d[a]-B*k)+M*(d[b]-B*(1-k))+np.eye(3)[c]*(d[c]-B)*h for k,h in [(0,-1),(1,-1),(1,1),(0,1)]],M+N) if (a,b) in ((0,1),(1,0),(2,0)) and a!=1 else None
  if B>0:
   # Edges at y/z and x/y or x/z, each once.
   for s in (-1,1):
    for t in (-1,1):
     quad([U*s*(d[1]-B*k)+Z*t*(d[2]-B*(1-k))+X*(d[0]-B)*h for k,h in [(0,-1),(1,-1),(1,1),(0,1)]],s*U+t*Z)
     for v in (-1,1):
      N=np.array([s,t,v]);q=[pt((d-B+np.eye(3)[j]*B)*N) for j in [0,1,2]];n=unit(N@A)
      self.add(q,[n]*3,[(.05,.1),(.05,.85),(.12,.92)],[(0,1,2) if s*t*v>0 else (2,1,0)],m)
 def revolve(self,o,profile,m,n=40,a=0,b=tau):
  # Ordered (x,r) profile around X. CCW in x,r has outward normals.
  o=np.array(o);h=np.linspace(a,b,n+1)[:,None];D=np.cos(h)*U+np.sin(h)*Z
  p=[];nn=[]
  for i,(x,r) in enumerate(profile):
   p.append(o+x*X+D*r)
   closed=profile[0]==profile[-1]
   x0,r0=profile[i-1 if i>0 else -2 if closed else 0]
   x1,r1=profile[i+1 if i<len(profile)-1 else 1 if closed else -1]
   t=unit(np.array([r1-r0,x0-x1]))
   nn.append(t[0]*X+t[1]*D)
  self.grid(p,nn,m,rev=True)
 def torus(self,o,R,r,m,n=48,k=7):
  self.revolve(o,[(r*cos(a),R+r*sin(a)) for a in np.linspace(0,tau,k+1)],m,n)
 def bar(self,a,b,w,h,m,bev=0):
  a=np.array(a);b=np.array(b);t=unit(b-a);right=unit(np.cross(t,X));l=np.linalg.norm(b-a)
  self.box((a+b)/2,(w,h,l),m,axes=(X,right,t),bevel=bev)
 def write(self,f):
  size=lambda x:f.write(struct.pack('<I',x))
  f.write(self.n.encode()+b'\n')
  F=np.array(self.f,dtype='<i4');P=np.array(self.p)-self.o;N=np.array(self.nm)
  D=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]])
  good=np.linalg.norm(D,axis=1)>1e-11
  # Godot uses clockwise triangles for its front faces.
  rev=(np.sum(D*(N[F[:,0]]+N[F[:,1]]+N[F[:,2]]),axis=1)>0)
  F[rev]=F[rev,::-1];F=F[good]
  print(self.n,len(P),len(F));size(len(P));size(F.size)
  for x in [P,N,self.uv]:
   assert np.isfinite(x).all();f.write(np.asarray(x,dtype='<f4').tobytes())
  f.write(F.tobytes())
W0=np.array([0,.34,.54]);W1=np.array([0,.34,-.54]);T0=np.array([0,.288,.062]);T1=np.array([0,0,-.416]);T2=np.array([-.077,.273,.136])
def wheel(b,w,k):
 n=(50,26,16)[k]
 if k==0:
  b.revolve(w,[(.013,.294),(.022,.302),(.0227,.322),(.019,.332),(.012,.339),(0,.34),(-.012,.339),(-.019,.332),(-.0227,.322),(-.022,.302),(-.013,.294),(.013,.294)],D,n)
  for s in (-1,1):
   b.revolve(w,[(s*.023,.310),(s*.023,.3145)],J,n)
   b.revolve(w,[(s*.016,.285),(s*.017,.292),(s*.016,.298),(s*.011,.303)],B,n)
  b.revolve(w,[(-.014,.286),(-.011,.279),(.011,.279),(.014,.286)],H,n)
  b.revolve(w,[(-.015,.296),(-.015,.291)],C,n)
  b.tube(w-.052*X,w+.052*X,.023,B,16)
  for s in (-1,1):
   b.tube(w+.027*s*X,w+.036*s*X,.038,H,14)
   b.tube(w+.037*s*X,w+.053*s*X,.015,S,12)
   b.tube(w+.054*s*X,w+.070*s*X,.011,S,6)
  for i in range(32):
   a=tau*i/32;t=a+(.38 if i%2 else -.38);s=(-1 if i%4<2 else 1)
   b.tube(w+s*.034*X+.032*(cos(t)*U+sin(t)*Z),w+.284*(cos(a)*U+sin(a)*Z),.00135,H,4,cap=False)
  for i in [-1,1]:
   b.box(w+i*.247*U,(.012,.021,.076),O,bevel=.002)
  b.tube(w+.277*U,w+.243*U,.00285,B,6)
  for s in (-1,1):
   for i in range(42):
    a=tau*i/42
    b.box(w+.338*(cos(a)*U+sin(a)*Z)+.012*s*X,(.013,.0024,.011),F,a)
 else:
  b.torus(w,.311,.028,D,n,5 if k==1 else 4)
  b.tube(w-.05*X,w+.05*X,.026,H,6)
  if k==1:
   for i in range(6):b.tube(w-.287*(U*cos(i*pi/6)+Z*sin(i*pi/6)),w+.287*(U*cos(i*pi/6)+Z*sin(i*pi/6)),.00235,H,3,cap=False)
def mudguard(b,w,front,k):
 a,t=(-1.04,1.12) if front else (-1.12,1.53)
 profile=[(-.035,.347),(-.031,.355),(-.02,.362),(.02,.362),(.031,.355),(.035,.347)] if k==0 else [(-.032,.35),(0,.369),(.032,.35)]
 b.revolve(w,profile[::-1],Y,(33,15,9)[k],a,t)
 if k==0:
  for s in (-1,1):
   for theta in (a+.07,t-.12):
    b.tube(w+s*.052*X,w+s*.034*X+.355*U*cos(theta)+.355*Z*sin(theta),.0035,H,6)
   b.revolve(w,[(.035*s,.348),(.034*s,.353)],B,30,a,t)
  if not front:
   b.revolve(w,[(-.031,.356),(.031,.356)],B,4,t,t+.164)
   b.box(w+U*.075+Z*.362,(.048,.047,.012),R,-.19,.004)
def saddle(b,k):
 t=np.array((0,.827,.192))
 if k==2:b.box(t,(.157,.068,.208),D,bevel=.012);return
 sections=[(-.171,.021,.025,-.014),(-.16,.031,.028,-.020),(-.115,.038,.027,-.022),(-.072,.046,.026,-.027),(-.027,.076,.032,-.037),(.016,.101,.041,-.041),(.058,.113,.055,-.031),(.109,.094,.057,-.02),(.122,.068,.053,-.009)]
 if k:sections=sections[::2]
 n=(18,9)[k];P=[];N=[]
 for z,w,h,d in sections:
  p=[];nn=[]
  for a in np.linspace(0,tau,n+1):
   v=sin(a);u=cos(a)
   y=(h+d)/2+(h-d)/2*v
   p.append(t+np.array([w*u,y,z]));nn.append(unit(X*u+U*v))
  P.append(p);N.append(nn)
 b.grid(P,N,D)
 for i,s in [(0,-1),(-1,1)]:
  b.add(P[i],[Z*s]*(n+1),[(.5,.5)]*(n+1),[(0,j,j+1) for j in range(1,n)],MA)
 if not k:
  for s in (-1,1):
   b.pipe([t+np.array([s*(w+.0005),(h+d)*.5,z]) for z,w,h,d in sections],.002,Y,6)
   b.pipe([(s*.021,.802,.061),(s*.021,.779,.096),(s*.021,.773,.244),(s*.038,.8,.272)],.006,H)
  b.box((0,.839,.316),(.082,.016,.018),Y,bevel=.003)
  b.box((0,.792,.243),(.115,.032,.043),B,bevel=.006)
def frame(b,k):
 n=(14,8,5)[k]
 b.tube((0,.298,.059),(0,.688,.157),.032,Y,n,.024)
 b.tube((0,.681,.156),(0,.793,.184),.018,S,n)
 b.tube((0,.654,.151),(0,.691,.16),.031,B,n)
 b.tube((0,.691,.16),(0,.701,.163),.026,H,n)
 b.tube((0,.588,-.416),(0,.807,-.416),.033,Y,n)
 b.tube((0,.774,-.416),(0,.809,-.416),.037,B,n)
 b.tube((0,.645,-.416),(0,.655,-.416),.037,A,n)
 # Broad curved step-through hydroformed frame.
 b.bez((0,.293,.071),(0,.347,-.043),(0,.392,-.085),(0,.451,-.129),.038,Y,n,(7,4,2)[k])
 b.bar((0,.419,-.095),(0,.739,-.416),.072,.089,Y,.018 if not k else .009)
 b.tube(T0-X*.058,T0+X*.058,.046,B,14)
 saddle(b,k)
 mudguard(b,W0,False,k)
 for s in [-1,1] if k<2 else [1]:
  b.pipe([(0,.292,.06),(s*.055,.305,.188),(s*.061,.341,.54),(s*.042,.585,.244),(0,.595,.127)],.014 if k<2 else .021,Y,n if k else 9)
  b.tube(W0+.051*s*X,W0+.07*s*X,.029,B,n)
 if not k:
  # Protected cable and twin brake levers.
  b.bez((-.028,.642,-.367),(-.029,.498,-.230),(-.028,.358,-.108),(-.049,.304,.074),.003,D,5)
  for s in [-1,1]:
   t=unit(np.array([0,.32,-.321]))*s;up=unit(np.array([0,.321,.32]))
   b.decal((s*.0367,.578,-.255),t*.308,up*.050,LOGO)
   b.tube((s*.024,.644,.154),(s*.043,.644,.154),.011,S,7)
   b.tube((s*.023,.644,.154),(s*.022,.619,.213),.008,B,7)
   b.tube((s*.036,.553,-.207),(s*.04,.553,-.207),.008,S,8)
  b.tube((0,.543,.116),(0,.585,.126),.031,B,14)
  b.tube((0,.531,.114),(0,.539,.115),.032,A,14)
  b.box((0,.578,.169),(.049,.043,.017),B,-.236,.004)
  b.box((0,.58,.181),(.041,.028,.009),R,-.236,.003)
  b.box((0,.610,.198),(.051,.027,.025),C,-.236,.005)
 # Serviceable right-hand chain case, fixed to bike.
 b.bar((.069,.279,.063),(.069,.332,.535),.053,.105,B,.012 if not k else 0)
 b.tube((.044,.288,.062),(.094,.288,.062),.105,B,24 if not k else 9)
 b.tube((.045,.34,.54),(.091,.34,.54),.067,B,16 if not k else 8)
 if not k:
  b.tube((.094,.288,.062),(.096,.288,.062),.091,C,27)
  b.tube((.096,.288,.062),(.098,.288,.062),.085,B,27)
  b.tube((.092,.34,.54),(.098,.34,.54),.045,H,16)
  b.tube((.098,.34,.54),(.105,.34,.54),.018,B,6)
  b.tube((.096,.331,.12),(.096,.366,.50),.005,Y,7)
  b.tube((-.037,.311,.105),(-.09,.276,.142),.022,H,9)
  b.tube((-.073,.273,.136),(-.098,.273,.136),.016,B,8)
 # Integrated rear lock & ID collar above rear tire.
 b.box((0,.706,.504),(.127,.104,.137),B,.05,.017 if not k else .006)
 for s in (-1,1):
  b.bar((s*.062,.722,.515),(s*.062,.591,.314),.046,.073,MA,.012 if not k else .004)
  if k<2:
   b.tube((s*.061,.621,.337),(s*.061,.313,.531),.011,Y,7)
   b.tube((s*.075,.582,.303),(s*.086,.582,.303),.018,H,9)
 b.box((0,.772,.512),(.14,.03,.144),Y,.17,.009)
 if not k:
  b.box((0,.782,.511),(.114,.025,.117),D,.17,.006)
  b.decal((0,.796,.5133),X*.092,unit(U*.17-Z)*.092,QR)
  b.decal((0,.725,.574),X*.103,U*.023,ID)
  b.box((0,.689,.575),(.097,.023,.01),R,-.07,.004)
  b.tube((-.041,.75,.577),(-.041,.75,.582),.004,GR,8)
  for s in (-1,1):
   # Spring lock cheeks, service plates and a cutaway coat guard.
   o=W0+s*.048*X
   b.revolve(o,[(0,.253),(0,.211)],Y,15,-.61,.39)
   b.revolve(o,[(0,.211),(0,.191)],B,15,-.61,.39)
   b.revolve(o,[(0,.191),(0,.159)],Y,15,-.61,.39)
   b.tube(W0+s*.046*X+U*.179-Z*.098,W0+s*.046*X+U*.344-Z*.028,.0063,C,7)
   b.decal(o+.222*U+s*.004*X-.018*Z,-s*.132*Z,.025*U,LOGO)
def crank(b,k):
 for s in [-1,1]:
  t=T0+s*.167*U
  b.tube(T0+.056*s*X,T0+.105*s*X,.018,H,9)
  b.bar(T0+.105*s*X,t+.105*s*X,.017,.023,B,.004 if not k else 0)
  b.tube(t+.097*s*X,t+.147*s*X,.011,S,7)
  if not k:b.tube(T0+.104*s*X,T0+.116*s*X,.011,S,6)
def pedal(b,w,k):
 b.box(w,(.089,.033,.094),D,bevel=.005 if not k else 0)
 if not k:
  for s in [-1,1]:b.box(w+s*.047*Z,(.061,.016,.004),O)
  for i in range(4):b.box(w+Z*(i-1.5)*.021+U*.014,(.083,.009,.005),C)
def kick(b):
 b.tube(T2,(-.197,.022,.182),.0105,B,8)
 b.box((-.202,.013,.184),(.044,.026,.047),D,bevel=.004)
def basket(b,k):
 spans=[(.128,.103,.025,.78),(.177,.133,.041,1.009)]
 def section(w,d,r,y,f):
  pts=[]
  for i in range(4):
   a=i*pi/2;u=1 if i in (0,3) else -1;v=1 if i in (0,1) else -1
   for x in np.linspace(a,a+pi/2,f):
    pts.append([u*(w-r)+cos(x)*r,y,v*(d-r)+sin(x)*r-.641])
  return np.array(pts)
 if k:
  p=section(*spans[0],2);q=section(*spans[1],2)
  for j in range(8):b.quad([p[j-1],q[j-1],q[j],p[j]],B)
  b.box((0,.78,-.641),(.26,.016,.211),C)
  b.box((0,1.007,-.641),(.35,.015,.267),B)
  b.box((0,.954,-.77),(.222,.053,.014),Y,.14)
  return
 lo=section(*spans[0],6);hi=section(*spans[1],6)
 for i in range(6):
  t=(i/5)**.86
  b.pipe(lo*(1-t)+hi*t,.0075 if i==5 else .003 if i else .006,B,6,True)
 for i in range(len(lo)):
  count=1 if i%6 else (10 if i%12==0 else 8)
  for t in np.arange(count)/count:
   a=lo[i-1]*(1-t)+lo[i]*t;c=hi[i-1]*(1-t)+hi[i]*t
   b.tube(a,c,.003 if i%6 or t==0 else .0023,B,5,cap=False)
 b.box((0,.782,-.641),(.257,.009,.208),B,bevel=.003)
 for i in range(-4,5):b.box((i*.024,.788,-.641),(.012,.005,.16),C,bevel=.001)
 b.box((0,.929,-.767),(.231,.076,.014),Y,-.135,.005)
 b.decal((0,.928,-.7755),-X*.203,unit(U-.135*Z)*.052,BIKE)
 for s in (-1,1):
  b.tube((s*.091,.788,-.709),(s*.036,.697,-.415),.009,B,7)
  b.tube((s*.103,.951,-.778),(s*.103,.951,-.782),.004,S,6)
  b.tube((s*.11,.812,-.727),(s*.158,1.,-.75),.005,C,7)
 b.box((0,.941,-.52),(.079,.11,.012),B,-.1,.004)
 b.tube((0,.939,-.516),(0,.909,-.423),.016,C,9)
def front(b,k):
 n=(12,7,5)[k]
 for s in [-1,1] if k<2 else [1]:
  b.bez((s*.057,.337,-.54),(s*.062,.379,-.479),(s*.059,.54,-.426),(s*.036,.632,-.416),.016,Y,n,(7,5,2)[k])
  b.tube(W1+s*.038*X,W1+s*.061*X,.028,MA,n)
 mudguard(b,W1,True,k)
 b.tube((0,.562,-.416),(0,.638,-.416),.041,B,n)
 b.tube((0,.799,-.416),(0,1.076,-.416),.023,C,n)
 b.tube((0,.842,-.416),(0,1.016,-.416),.024,Y,n)
 b.tube((0,1.023,-.416),(0,1.078,-.416),.031,B,n)
 for s in [-1,1]:
  b.pipe([(0,1.066,-.416),(s*.114,1.066,-.416),(s*.16,1.08,-.374),(s*.213,1.087,-.337),(s*.321,1.09,-.328)],.0125,B,7)
  b.tube((s*.21,1.087,-.338),(s*.328,1.09,-.327),.0185,MA,n)
  b.tube((s*.327,1.09,-.327),(s*.333,1.09,-.327),.02,Y,n)
  if not k:
   for j in range(9):
    p=np.array([s*(.22+j*.012),1.087+j*.00031,-.337+j*.00103])
    b.tube(p-X*.001,p+X*.001,.019,F,7,cap=False)
   b.box((s*.204,1.086,-.345),(.037,.041,.047),B,bevel=.006)
   b.tube((s*.204,1.082,-.354),(s*.226,1.07,-.386),.008,H,6)
   b.tube((s*.226,1.07,-.386),(s*.311,1.057,-.383),.006,B,7)
   b.bez((s*.197,1.088,-.36),(s*.168,1.106,-.496),(s*.025,1.028,-.422),(s*.023,.922,-.431),.003,D,6)
 b.box((0,1.091,-.416),(.105,.043,.11),B,.248,.009 if not k else 0)
 if not k:
  b.box((0,1.098,-.413),(.095,.042,.105),Y,.248,.007)
  b.decal((0,1.1196,-.4075),X*.071,unit(.249*U-Z)*.071,QR)
  b.tube((-.158,1.071,-.378),(-.158,1.11,-.378),.023,H,12)
  b.tube((-.158,1.11,-.378),(-.158,1.122,-.378),.024,B,13,.007)
  b.tube((-.158,1.122,-.378),(-.158,1.125,-.378),.006,Y,9)
  b.box((-.173,1.09,-.353),(.023,.009,.045),D,.55,.004)
  b.box((0,.753,-.625),(.052,.036,.295),B,bevel=.006)
  b.tube((0,.752,-.741),(0,.752,-.811),.042,B,16,.051)
  b.tube((0,.752,-.811),(0,.752,-.818),.044,H,16)
  b.tube((0,.752,-.818),(0,.752,-.828),.037,J,16,.03)
  b.tube((0,.752,-.828),(0,.752,-.83),.019,L,16)
 basket(b,k)
def bench(b,k):
 # Heat-treated oak, bronze washers, enamel-black cast iron. Seat face at .46.
 for i in range(6):
  z=-.194+i*.076;h=.46-(.007 if i==0 else .004 if i==5 else 0)
  b.box((0,h-.021,z),(2.35,.042,.068),WOODS[i],0,.005 if k==0 else 0)
 for i in range(5):
  h=.526+i*.088;z=.229+(h-.51)*.20
  b.box((0,h,z),(2.35,.079,.042),WOODS[8+i],.195,.004 if k==0 else 0)
  if not k:
   for s in [-1,1]:
    for xx in (-.019,.019):
     p=np.array((s*.929+xx,h+.004,z-.021));q=unit(.192*U-Z)
     b.tube(p,p+q*.003,.0065,BR,7)
 for s in [-1,1]:
  x=s*.929
  b.box((x,.395,.007),(.079,.043,.513),B,0,.008 if k<2 else 0)
  b.bar((x,.397,.232),(x,.914,.337),.074,.041,B,.006 if not k else 0)
  for v in [-1,1]:
   z=.02+v*.197
   b.bar((x,.021,z),(x,.396,.026+v*.102),.076,.043,B,.008 if not k else 0)
   b.box((x,.013,z),(.124,.026,.112),B,bevel=.006 if not k else 0)
   if not k:
    for j in (-1,1):
     b.tube((x+.047*j,.024,z),(x+.047*j,.033,z),.009,H,6)
    b.bar((x+.036*s,.066,z-v*.013),(x+.036*s,.342,.025+v*.112),.008,.014,C,.0025)
  if k==2:continue
  b.bez((x,.141,-.147),(x,.277,-.126),(x,.272,.163),(x,.161,.171),.016,B,7,8 if k==0 else 4)
  b.bar((x,.191,0),(x,.381,0),.037,.032,B)
  b.tube((x-.056,.248,0),(x+.056,.248,0),.059,B,14)
  b.tube((x+s*.056,.248,0),(x+s*.059,.248,0),.041,BR,14)
  b.tube((x+s*.059,.248,0),(x+s*.06,.248,0),.035,B,14)
  if not k:
   b.decal((x+s*.061,.248,0),-s*.059*Z,U*.013,ID)
   b.bar((x+s*.038,.46,.247),(x+s*.038,.886,.333),.007,.019,C,.002)
   for i in range(6):
    z=-.194+i*.076;h=.46-(.007 if i==0 else .004 if i==5 else 0)
    for a in (-1,1):b.tube((x+.017*a,h-.002,z),(x+.017*a,h+.002,z),.006,H,8)
 b.box((0,.39,.152),(2.029,.04,.032),B,bevel=.003 if not k else 0)
 b.box((0,.39,-.154),(2.029,.04,.032),B,bevel=.003 if not k else 0)
def main():
 with open(P/'meshes.bin','wb') as f:
  for name,origin,fn in [('Frame',zero,lambda b:frame(b,0)),('Fork',T1,lambda b:front(b,0)),('Wheel',W0,lambda b:wheel(b,W0,0)),('Crank',T0,lambda b:crank(b,0)),('Pedal',T0+X*.133+U*.167,lambda b:pedal(b,T0+X*.133+U*.167,0)),('Stand',T2,kick)]:
   b=Mesh(name,origin);fn(b);b.write(f)
  for k in (1,2):
   b=Mesh(['','Town','Distant'][k]);frame(b,k);front(b,k);wheel(b,W0,k);wheel(b,W1,k);b.write(f)
  for k in range(3):b=Mesh(['Seat','Street','Block'][k]);bench(b,k);b.write(f)
if __name__=='__main__':main()
