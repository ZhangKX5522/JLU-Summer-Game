"""Lake rushes and low understory. Distinct curved leaves break up the dense blades."""
import random
from math import sin,cos,pi,tau
from pathlib import Path
from PIL import Image,ImageDraw
import numpy as np
rng=random.Random(1429)
U=rng.uniform
up=np.array([0.,1.,0.])
def polar(a):return np.array([cos(a),0,sin(a)])
def norm(q):return q/np.linalg.norm(q)
def forms(Mesh):
 atlas=Image.new('RGBA',(1024,512));d=ImageDraw.Draw(atlas)
 # Wispy buff panicle. Fine barbs swept out from spikelets on the stem.
 d.line([(256,511),(252,170),(267,31)],(195,169,94),7)
 for i in range(55):
  u=i/55
  x=256+sin(4*u)*9;y=438-u*348
  end=x+(-1)**i*U(57,184)*(1-u*.82);yy=max(12,y-U(63,136))
  d.line([(x,y),(end,yy)],(211,189,114),3)
  for j in range(27):
   s=U(.12,1)
   a=x+(end-x)*s;b=y+(yy-y)*s
   d.line([(a,b),(a+U(-18,18)+(end-x)*.126,max(10,b-U(6,36)))],(rng.randint(202,253),rng.randint(169,220),rng.randint(106,166)),rng.randint(1,5))
 for j in range(51):
  x=U(660,870);y=U(34,225)
  dx=U(-148,148);radius=U(2,6)
  for i in range(9):
   v=i/8
   a=x+dx*(.3*v+.7*v*v)
   b=510-(510-y)*v-abs(dx)*.6*sin(pi*v)
   w=radius*(1-v**3)
   if i:
    d.polygon([lo,hi,(a+w,b),(a-w,b)],(int(81+48*v),int(102+49*v),int(37+23*v)))
    d.line([lo,(a-w,b)],(159,172,83),1)
   lo,hi=(a-w,b),(a+w,b)
 atlas.save(Path(__file__).parent/'lab/nature/sedge.png')
 m=Mesh()
 def strip(points,widths,axis,tag,col):
  base=len(m.v)
  for i,q in enumerate(points):
   t=i/(len(points)-1)
   for k in (-1,1):
    p=q+axis*widths[i]*k
    n=norm(up*.88+axis*k*.64+p*.62)
    m.v.append((*p,*n,(k+1)*.5,t,*(np.asarray(col)*(.41+.59*t)),tag))
   if i:
    a=base+(i-1)*2
    m.t.extend([a,a+1,a+2,a+2,a+1,a+3])
 for j in range(11):
  a=j*2.399;f=polar(a)
  h=U(.55,1.03);w=U(.008,.021);r=U(.16,.57)
  st=f*U(.01,.116)
  strip([st+f*r*t*t+up*(t*h+.22*sin(t*pi)) for t in (0,.38,.72,1.)],[w*.74,w,w*.65,.0004],polar(a+1.57),.05,[.18,.254,.058])
 for i in range(2):
  strip([up*-.03,up*.81],[.43,.52],polar(i*1.57),.63,[1.,1.,1.])
  stem=polar(.27)*.113+up*1.013
  strip([np.zeros(3),stem],[.008,.0051],polar(i*1.57),.05,[.29,.31,.085])
  strip([stem-up*.033,stem+up*.21+polar(.27)*.048],[.047,.051],polar(i*1.57),.36,[1.,1.,1.])
 return m
def stands(paths,site,add):
 pts=paths['清湖南岸'][:-1]
 for k in range(4):
  pts=[(x*(1-i)+u*i,y*(1-i)+v*i) for (x,y),(u,v) in zip(pts,pts[1:]+pts[:1]) for i in (.25,.75)]
 cx,cy=np.mean(pts,axis=0)
 for i,(x,y) in enumerate(pts):
  theta=i*pi/36
  if sin(2*theta)+.69*sin(3.1*theta)<-.67:continue
  for j in range(13):
   r=U(.968,1.014)
   xx=cx+(x-cx)*r+U(-.91,.91);yy=cy+(y-cy)*r+U(-.91,.91)
   if 45<xx<74 and 782<yy<795:continue
   dx=xx-54.1;dz=785.9-yy
   if abs(.917*dx+.399*dz)<9.42 and abs(-.399*dx+.917*dz)<3.47:continue
   h,s=site(xx,yy)
   if s not in (6,1) and abs(h-.081)>.009:continue
   size=U(.44,1.11)*(.92+.19*cos(xx*.72)+.10*sin(yy*.48))
   shade=U(.7,1.23)
   add(4,xx,yy,.045,U(.72,1.16),U(.69,1.12),size,(shade*U(.75,1.19),shade,shade*.91))
