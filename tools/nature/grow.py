"""Rebuild tree prototypes, twig cutouts and projected crowns from JLU tree placements.
Run after extract.py using Python 3, Pillow and NumPy. No external textures required
except the existing Poly Haven Bark Brown 02 in the supplied campus assets.
"""
import random, struct, math, shutil
from math import sin,cos,pi,tau
import os
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
here=Path(__file__).resolve().parent
out=here/'lab/nature'
out.mkdir(exist_ok=True,parents=True)
shutil.copyfile(Path(os.environ.get('C', here.parents[2]/'JLU-Campus-Blender'))/'assets/bark_brown_02_Diffuse.jpg',out/'trunk.jpg')
p=512
atlas=Image.new('RGBA',(4*p,4*p),(0,0,0,0))
rng=random.Random(1829)
U=rng.uniform
def tup(a):
 return tuple(max(0,min(255,round(i))) for i in a)
def tone(c,g):return tup((i*k if isinstance(k,float) else i*k for i,k in zip(c,(g,g,g))))
def put(slot,image):
 atlas.paste(image,((slot%4)*p,(slot//4)*p))
def spray(idx):
 img=Image.new('RGBA',(p,p));d=ImageDraw.Draw(img)
 iswillow=idx in (5,6)
 base=[(118,153,66),(112,143,60),(131,159,77),(92,135,73),(122,137,63),(149,170,75),(150,171,72),(117,144,78)][idx]
 def grow(x,y,theta,dist):return (x+sin(theta)*dist,y-cos(theta)*dist)
 def leaf(x,y,a,length,width):
  a+=U(-.31,.31)
  # Folded green blades with asymmetrical edges, fine ribs and a raised vein.
  x1,y1=grow(x,y,a+U(-.09,.09),length)
  if not(5<x1<507 and 5<y1<507 and 6<x<506 and 5<y<507):return
  c=tup([base[i]*z for i,z in enumerate((U(.83,1.13),U(.95,1.04),U(.75,1.17)))])
  c=tone(c,U(.62,1.19)*(1.17-y/1520))
  x2,y2=grow(x,y,a+U(-.09,.09),length*.51)
  for sign in (-1,1):
   col=tone(c,U(.88,1.06) if sign==-1 else U(.96,1.22))
   edge=[(x,y)]
   for t in range(1,7):
    f=t/7;xx=x+(x1-x)*f;yy=y+(y1-y)*f
    offset=width*sin(pi*f)**.72*(1.17-.4*f)*sign*U(.82,1.14)
    if idx==4 and t%2==0:offset*=1.28
    edge.append((xx+cos(a)*offset,yy+sin(a)*offset))
   edge.extend([(x1,y1),(x2,y2)])
   d.polygon(edge,fill=col)
   if width>5:
    # Curl the margins towards the shade. Reserve the central ridge for
    # the highlighted midrib and connect it to the secondary veins.
    inner=[]
    for k,(px,py) in enumerate(edge[:8]):
     t=k/7
     inner.append((px*.63+(x+(x1-x)*t)*.37,py*.63+(y+(y1-y)*t)*.37))
    d.polygon(edge[:8]+inner[::-1],fill=tone(col,.91 if sign>0 else .84))
    d.line(edge[:8],tone(col,1.07 if sign>0 else .73),1)
    for k in range(2,7):
     t=(k-1.04)/7
     ridge=(x+(x1-x)*t,y+(y1-y)*t)
     rib=((edge[k][0]+ridge[0])*.5+(x1-x)*.043,(edge[k][1]+ridge[1])*.5+(y1-y)*.043)
     d.line([ridge,rib,inner[k]],tone(col,1.12 if k%2 else 1.20),1)
     if width>9:d.line([rib,inner[k-1]],tone(col,1.08),1)
  d.line([(x,y),(x2,y2),(x1,y1)],tone(c,U(1.19,1.39)),1)
 def rachis(x,y,a,length,depth,r):
  n=9 if depth==0 else 7
  a0=a
  m=[]
  for j in range(n):
   v=(j+1)/n
   a+=U(-.135,.135)
   a=.84*a+.16*a0
   u,w=grow(x,y,a,length/n)
   d.line([(x,y),(u,w)],tone((99,90,47),U(.86,1.12)),max(1,round(r*(1.-v*.85))))
   m.append((u,w,a,v));x,y=u,w
  for j,(x,y,a,v) in enumerate(m):
   side=1 if (idx+j+depth)%2 else -1
   if depth==0:
    if j==0:continue
    ang=a+side*(1.06-v*.55+U(-.16,.16))
    rachis(x,y,ang,U(168,238)*(1.-v*.315),1,2.3)
   elif depth==1:
    if j%2==0 or j>3:
     rachis(x,y,a+side*U(.48,.98),U(54,89),2,1.1)
    leaf(x,y,a-side*U(.43,1.33),U(31,54),U(7.5,14))
   elif j>0:
    leaf(x,y,a+side*(1.13-.52*v+U(-.4,.34)),U(27,50),U(6.9,12.7)*(.74 if idx==2 else 1.))
  leaf(x,y,a,U(29,44),U(7,13))
 if iswillow:
  for q in range(0,9):
   x=256;y=506;off=(q-4)*50;len1=U(280,480)
   for t in range(1,33):
    j=t/32
    xx=256+off*(1-(1-j)**3)+sin(j*9+q*2.54)*j*18;yy=506-j*len1
    d.line([(x,y),(xx,yy)],(122,116,61),2 if j<.35 else 1)
    leaf(xx,yy,(-1)**t*U(.17,.58)+off*.00071,U(25,48),U(2.8,5.4));x,y=xx,yy
 else:
  rachis(256,505,U(-.145,.145),U(334,372),0,5.)
  for sign in (-1,1):
   for q in range(2):
    rachis(256,501-U(0,31),sign*U(.41,1.12),U(176,243),1,3)
 return img
sprays=[spray(i) for i in range(8)]
for i,g in enumerate(sprays):put(i,g)
print('spray coverage', [round(np.mean(np.asarray(im)[:,:,3]>0),2) for im in sprays],flush=True)
up=np.array([0.,1.,0.])
def unit(v):return v/max(1e-8,np.linalg.norm(v))
def polar(a,alt=0):return np.array((cos(a)*cos(alt),sin(alt),sin(a)*cos(alt)))
def xyz(x,y,z):return np.array((x,y,z),float)
def uv(slot,fx,fv):return ((slot%4+fx)*.25,(slot//4+fv)*.25)
class BranchMesh:
 def __init__(self):self.v=[];self.t=[]
 def tube(self,ps,rads,n):
  k=len(self.v);h=0.;pre=None
  for j,(c,r) in enumerate(zip(ps,rads)):
   tang=unit(ps[min(j+1,len(ps)-1)]-ps[max(0,j-1)])
   v=unit(np.cross(tang,pre if pre is not None else xyz(.0,0.,1.)));w=unit(np.cross(v,tang));pre=w
   if j:h+=np.linalg.norm(c-ps[j-1])
   for l in range(n+1):
    m=w*cos(tau*l/n)+v*sin(tau*l/n)
    # Periodic longitudinal fluting keeps the seam closed even at the
    # buttress roots and lends neighbouring sections a common growth axis.
    theta=tau*l/n
    fold=cos(theta*5.+.15*j)+.33*sin(theta*3.-j*.18)
    hole=c+m*r*(1.+.043*fold+.025*sin(theta*2.+j*.53))
    g=.868+.073*fold+.023*cos(theta*3.+j)
    self.v.append((*hole,*m,l/n*max(.5,rads[0]*tau/1.1),h/1.76,g,g*.944,g*.88,0.))
   if j:
    for l in range(n):
     a=k+(n+1)*j+l;b=a-n-1
     self.t.extend((a,a+1,b,b,a+1,b+1))
 def twig(self,origin,along,side,slot,level,k,mult,far=False,bend=False):
  start=len(self.v)
  arc=unit(np.cross(side,along))*.103+up*.067
  for s,f in [(-1,0),(1,0),(-1,1),(1,1)]+([(-1,.47),(1,.47)] if bend else []):
   pos=origin+along*f+side*s*.5
   if bend and f==.47:pos+=arc*(.98+s*.29)
   normal=unit(xyz(pos[0],(pos[1]-4)*.71+.45,pos[2])*.66+np.array([0.,.37,0.])+s*side*.48+along*.14)
   if far:normal=unit(xyz(pos[0],2.4+f*3.,pos[2]))
   bright=min(1,max(.23, (.63+f*.35)*level)) if not far else 1.
   self.v.append((*pos,*normal,*uv(slot,(s+1)*.5,1.-f),*(np.asarray(mult)*bright), (.31+.42*f) if not far else 1.))
  self.t.extend(start+q for q in ((0,1,4,4,1,5,4,5,2,2,5,3) if bend else (0,1,2,2,1,3)))
 def write(self,stream):
  stream.write(struct.pack('<II',len(self.v),len(self.t)))
  stream.write(np.asarray(self.v,dtype='<f4').tobytes())
  stream.write(np.asarray(self.t,dtype='<i4').tobytes())
def sweep(points, radii, steps=2):
 # Interpolating Hermite along the branch preserves all junctions.
 out=[];rs=[]
 for i in range(len(points)-1):
  a,b=points[i:i+2]
  tangent=(b-points[max(0,i-1)])*.5
  delta=(points[min(len(points)-1,i+2)]-a)*.5
  for j in range(steps):
   t=j/steps
   q=(2*t**3-3*t*t+1)*a+(t**3-2*t*t+t)*tangent+(-2*t**3+3*t*t)*b+(t**3-t*t)*delta
   out.append(q)
   rs.append((1.-t)*radii[i]+t*radii[i+1])
 return out+[points[-1]],rs+[radii[-1]]

def grow_tree(k):
 rng.seed(3937+151*k)
 high=BranchMesh();mid=BranchMesh();far=BranchMesh()
 willow=k==5;slim=k==2
 W=[1.04,.99,.58,.95,.88,1.14][k];H=[1.,1.,1.07,1.,.84,.92][k]
 trunk=[xyz(.105*sin(t*.69)+t*.022,(t-.31)*.85*H,.065*cos(t*.96)-.05) for t in range(12)]
 trunk[1][1]=.105
 stem=[.345,.232,.197,.181,.153,.131,.11,.095,.084,.065,.04,.008]
 high.tube(*sweep(trunk,stem),12);mid.tube(trunk[::2],stem[::2],6)
 for l in range(8):
  direction=polar(l*tau/8+U(-.27,.27))
  shoulder=trunk[1]+up*U(.25,.77)
  foot=direction*U(.57,.79)-up*.17
  high.tube(*sweep([shoulder,trunk[1]+direction*.23+up*.045,foot],[.086,.119,.044]),6)
 shoots=[]
 scaffold=[]
 for j in range(22):
  e=(j+.5)/22;az=j*2.39996+U(-.34,.34)
  point=2.94+6.7*e+.26*sin(j*1.23+k*3.1)
  t=int(point);point-=t
  base=trunk[t]*(1.-point)+trunk[t+1]*point
  radius=W*U(2.6,3.52)*math.sqrt(1-e**2)*(1.09 if .21<e<.62 else 1.)
  # Vary crown aspect and branch hierarchy by species. Retain overall
  # span while creating irregular gaps between the secondary limbs.
  radius*=1.+.124*sin(az*2+k)+.078*cos(az*3.-k*.5)
  if slim:radius*=.81+e*.3
  head=polar(az)*radius+up*((4.23+4.88*e+U(-.47,.45))*H)
  if willow:head+=up*1.37*(1-e)
  core=base+(head-base)*.36+polar(az+pi*.5)*U(-.34,.34)+up*U(-.11,.46)
  fork=core+(head-core)*.58+polar(az+pi*.5)*U(-.2,.2)+up*U(-.17,.16)
  path=[base,core,fork,head]
  rs=[.099*(1-e*.44),.062*(1-e*.32),.031,.0084]
  trunk_radius=stem[t]*(1-point)+stem[t+1]*point
  # Narrow collars and a flare at the union of each supporting limb.
  collar=base+unit(core-base)*trunk_radius*.87
  high.tube(*sweep([base,collar,core,fork,head],[rs[0]*1.38,rs[0]*1.17,*rs[1:]],2),6)
  mid.tube(path,rs,3)
  scaffold.append(path)
  for z in range(5):
   sign=(-1)**z
   ang=az+sign*(.94 if z>1 else 1.54)+U(-.39,.39)
   if z==4:ang=az+U(-.49,.49)
   src=[core,core,fork,fork,head][z]
   c=src+polar(ang)*U(.34,.86)*W+up*U(.15,.7)
   h=U(.31,1.08) if not willow else U(.04,.77)
   tip=c+polar(ang,h)*U(.57,1.16)*W
   high.tube([src,c,tip],[.028,.017,.004],4)
   if not z%2:mid.tube([src,tip],[.027,.007],3)
   strength=U(.64,1.06)*(.79+e*.26)
   mul=[(1.,1.,1.),(.76,.89,.83),(1.,1.,.91),(.69,.86,.85),(1.,.24,.31),(1.,1.,.82)][k]
   slot=rng.choice([[0,0,1,7],[3,7,1],[2,1,7],[3,1,3],[4],[2,1]][k])
   sides=polar(ang+pi*.5)
   for q in range(2):
    d=polar(ang+U(-.38,.38),h+U(-.71,.45))
    d[1]+=.16
    side=unit(np.cross(d,sides+up*U(-.5,.5))) if q==0 else sides+up*U(-.42,.42)
    size=U(1.16,1.82)*(.79 if slim else 1.)
    side=unit(side)*size
    tangent=unit(np.cross(side,np.cross(d,side)))*size*U(.85,1.17)
    origin=(tip*.17+c*.83) if q==0 else c
    if e<.13 and tangent[1]<-.65:tangent[1]=-.62
    high.twig(origin,tangent,side,slot,strength,k,mul,bend=True)
    # Match the outer silhouette at the LOD seam, especially on the
    # exposed end shoots. Coarser inner branches still use one spray.
    if q==z%2 or z==4:mid.twig(origin,tangent*1.064,side*1.119,slot,strength,k,mul)
    shoots.append((origin,tangent,side,slot,strength))
    if q==1 and z in (2,4):
     small=unit(side*.77+tangent*.26+up*.32)*.79
     along=tangent*.45+side*.236+up*.074
     root=origin+tangent*.53
     high.twig(root,along,small,slot,min(1.,strength*1.21),k,mul,bend=True)
     mid.twig(root,along,small,slot,min(1.,strength*1.21),k,mul)
     shoots.append((root,along,small,slot,strength))
   if willow and z>=1:
    w=U(.7,1.29);end=tip+up*.17;side=polar(ang+pi*.5)
    tangent=polar(ang)*.38-up*min(U(2.8,5.73),tip[1]-1.22)
    slot=rng.choice([5,6])
    high.twig(end,tangent,side*w,slot,strength,k,mul,bend=True)
    high.twig(end,tangent,polar(ang)*w,slot,strength,k,mul,bend=True)
    mid.twig(end,tangent,side*w*1.29,slot,strength,k,mul)
    shoots.append((end,tangent,side*w,slot,strength))
 # Orthographic images for long-distance crossed proxies. Project brush branches back-to-front.
 size=13.3
 def pt(x):return (round(256+x[0]*p/size),round(p-10-x[1]*p/size))
 g=Image.new('RGBA',(p,p))
 draw=ImageDraw.Draw(g)
 for path in [trunk]+scaffold:
  for n,(a,b) in enumerate(zip(path,path[1:])):
   draw.line([pt(a),pt(b)],(83,69,49),max(1,int((stem[n] if path is trunk else .067)*p/size*2.1)))
 for o,t,s,slot,light in sorted(shoots,key=lambda l:l[0][2]):
  a=pt(o);b=pt(o+t);d=pt(o+s)
  ma=np.asarray([[d[0]-a[0],a[0]-b[0]],[d[1]-a[1],a[1]-b[1]]],float)
  if abs(np.linalg.det(ma))<160:continue
  corners=np.asarray([np.asarray(a)+ma@np.array([x,y]) for x in (-.5,.5) for y in (0.,-1.)])
  top=corners.min(0).astype(int);box=tuple(np.maximum(2,np.ceil(corners.max(0)-top).astype(int)))
  inv=p*np.linalg.inv(ma);offset=np.asarray([256,512])+inv@(top-np.asarray(a))
  coords=np.column_stack([inv,offset]).ravel()
  im=sprays[slot].transform(box,Image.Transform.AFFINE,coords,Image.Resampling.BILINEAR)
  val=min(1.,max(.56,light*.44+.42+.13*(o[1]-4)/5+.07*o[2]))
  im=im.point([[round(j*val) for j in range(256)]*3+list(range(256))][0])
  g.alpha_composite(im,dest=tuple(top))
 put(8+k,g)
 for i in range(2):
  far.twig(up*(-size*10/p),up*size,polar(i*pi*.5)*size,8+k,1.,k,mul,True)
 return high,mid,far
with open(here/'trees.mesh','wb') as stream:
 for k in range(6):
  stages=grow_tree(k)
  print(k,[len(m.t)//3 for m in stages],flush=True)
  for model in stages:model.write(stream)
 from understory import build_forms,site_data
 for m in build_forms(BranchMesh,put):m.write(stream)
 site_data()
atlas.save(out/'spray.png')
