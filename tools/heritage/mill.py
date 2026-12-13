"""Local +Z faces the reader. Geometry in metres. Batch coordinates in source/gate.py, east.py."""
from pathlib import Path
import numpy as np,math,struct,os
from PIL import Image, ImageFont, ImageDraw, ImageFilter
P=Path(__file__).resolve().parent
OUT=P/'stage'
src=P.parents[1]/'game/world/insc.jpg'
rng=np.random.default_rng(402)
# Isolate the actual four brush silhouettes. Preserve the edge strokes touching
# the frame by allocating a blank border before filtering or mipmap generation.
W,H=2048,1024
sil=np.array(Image.open(src).convert('L'),dtype=float)
glyph=Image.fromarray(np.uint8(np.clip((231-sil)/205,0,1)*255)).resize((1880,535),Image.Resampling.LANCZOS)
m=Image.new('L',(W,H),0)
m.paste(glyph,((W-1880)//2,round((2.53-2.1615)*W/4.8)))
font=ImageFont.truetype(os.environ.get("JLU_SERIF","/System/Library/Fonts/Supplemental/Times New Roman.ttf"),109)
pen=ImageDraw.Draw(m)
word='JILIN  UNIVERSITY'
length=sum(font.getlength(c)+10 for c in word)-10
cursor=(W-length)/2
for c in word:
 pen.text((cursor,(2.53-.714)*W/4.8+36),c,font=font,fill=255,anchor='ls')
 cursor+=font.getlength(c)+10
def filt(r):return np.asarray(m.filter(ImageFilter.GaussianBlur(r)),dtype='f')/255
# Mill shallow bevels beside deeper vermilion fields.
ink=np.clip((filt(.93)-.12)*1.36,0,1)
deep=filt(3.7)*.63+filt(1.55)*.37
deep[690:]*=.40
dy,dx=np.gradient(deep)
nx=np.clip(8.3*dx,-1,1)*.5+.5;ny=np.clip(-8.3*dy,-1,1)*.5+.5
Image.fromarray(np.uint8(np.stack((ink,deep,nx,ny),axis=-1)*255)).save(OUT/'cuts.png')
# Granitic gneiss. Layered felspar, quartz stringers and biotite flecks.
N=1024
def noise(w,h):
 t=rng.standard_normal((h,w)).astype('f')
 t=np.tile(t,(3,3))
 # Bicubic kernel with repeated edges. Downsample only the center tile.
 return np.asarray(Image.fromarray(t).resize((3*N,3*N),Image.Resampling.BICUBIC),dtype='f')[N:2*N,N:2*N]
y,x=np.indices((N,N))
a=noise(4,5);b=noise(9,21);c=noise(23,66);d=noise(55,113);e=noise(230,270);f=noise(673,752)
flow=2*np.pi*(3*y+x)/N+1.67*a+.78*b+.22*c+.086*d
g=np.cos(flow)
quartz=np.exp(-np.square(g*8))*.10 +np.exp(-np.square(g*24))*.14
fleck=(e+.6*f)**2
albedo=.487+.055*a+.047*b+.038*c+.043*d+.093*e+.107*f-.078*np.clip(fleck-.94,0,2.2)+quartz+.031*np.sin(flow*3.)
pores=np.maximum(0, -e*.48-f*.28-.52)
height=.53+.075*d+.098*e+.064*f-.18*pores+.09*c+.033*b+quartz*.1
mineral=np.clip(np.stack((albedo,height,.49+.213*a-.103*b+.17*d, .58+.1*e+.143*f),axis=-1),0,1)
Image.fromarray(np.uint8(mineral*255)).save(OUT/'stone.png')
fout=open(OUT/'mesh.bin','wb')
def save(p,faces,norm=None,uv=None):
 p=np.array(p,dtype='f');f=np.array(faces,dtype='<i4')
 if norm is None:
  norm=np.zeros_like(p)
  n=np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]])
  for k in range(3):np.add.at(norm,f[:,k],n)
  norm/=np.maximum(1e-10,np.linalg.norm(norm,axis=1,keepdims=True))
 if uv is None:uv=np.zeros((len(p),2))
 print(len(p),len(f),p.min(0),p.max(0),np.min(np.linalg.norm(norm,axis=1)))
 fout.write(struct.pack('<II',len(p),f.size))
 for v in [p,norm,uv]:fout.write(np.asarray(v,'<f').tobytes())
 fout.write(f[:,::-1].tobytes())
def front(east=False):
 # A conforming patch, adaptively subdivided around stroke boundaries.
 if east:
  xx=np.linspace(-7.373,7.373,108);yy=np.linspace(.852,2.928,30)
 else:
  xx=np.linspace(-2.405,2.405,77);yy=np.linspace(.44,2.303,31)
 n=5
 X=np.linspace(xx[0],xx[-1],n*(len(xx)-1)+1)
 Y=np.linspace(yy[0],yy[-1],n*(len(yy)-1)+1)
 x,y=np.meshgrid(X,Y)
 if east:
  a=x*(4.4064/9.8);b=1.5345+(y-1.90)*(1.254/1.92);depth=.023;base=.625
 else:
  a=x;b=y;depth=.014;base=1.11
 u=np.clip(np.int32((a+2.4)*W/4.8),0,W-1)
 v=np.clip(np.int32((2.53-b)*W/4.8),0,H-1)
 relief=deep[v,u]
 if east:relief[y<=.91]=0
 z=base-depth*relief
 vertices=np.stack((x,y,z),2).reshape(-1,3)
 normals=np.zeros_like(vertices);normals[:,2]=1.
 key=np.arange(x.size).reshape(x.shape)
 faces=[];nx=len(xx)-1;ny=len(yy)-1
 edge=np.zeros((ny+2,nx+2),bool)
 for j in range(ny):
  for i in range(nx):
   h=relief[j*n:j*n+n+1,i*n:i*n+n+1]
   edge[j+1,i+1]=np.ptp(h)>.032
 for j in range(ny):
  for i in range(nx):
   k=key[j*n:j*n+n+1,i*n:i*n+n+1]
   if edge[j+1,i+1]:
    for r in range(n):
     for s in range(n):
      q=k[r,s];a1=q+1;a2=q+len(X);faces.extend([(q,a1,a2),(a2,a1,a2+1)])
   else:
    boundary=[]
    for side,yes in zip([k[0,:],k[:,-1],k[-1,::-1],k[::-1,0]],[edge[j,i+1],edge[j+1,i+2],edge[j+2,i+1],edge[j+1,i]]):
     boundary.extend(side[:-1] if yes else side[:1])
    if len(boundary)==4:
     p,q,r,s=boundary;faces.extend([(p,q,s),(q,r,s)])
    else:
     for a0,b0 in zip(boundary,boundary[1:]+boundary[:1]):
      faces.append((a0,b0,k[2,2]))
 ids,flat=np.unique(np.asarray(faces),return_inverse=True)
 save(vertices[ids],flat.reshape(-1,3),normals[ids])
 return np.vstack([vertices[a] for a in [key[0,:-1:n],key[:-1:n,-1],key[-1,:0:-n],key[:0:-n,0]]])
rim=front()
def rock():
 poly=np.array([(-5.38,.02),(-5.46,.79),(-5.04,1.49),(-4.95,1.79),(-4.13,2.32),(-3.1,2.4),(-2.72,2.57),(-1.55,2.54),(-.6,2.68),(.15,2.51),(1.82,2.45),(2.88,2.58),(4,2.33),(4.91,1.87),(5.32,1.09),(5.31,.69),(5.72,.02)])
 poly*=np.array([.72,1.1])
 center=np.array([0,1.353])
 # Soften the surveyed contour while retaining asymmetric shoulders.
 for _ in range(3):
  a=np.roll(poly,-1,axis=0)
  poly=np.stack([poly*.82+a*.18,poly*.18+a*.82],axis=1).reshape(-1,2)
 def project(d):
  prev=np.roll(poly,-1,axis=0)-poly
  den=prev[:,1]*d[0]-prev[:,0]*d[1]
  off=poly-center
  with np.errstate(divide='ignore',invalid='ignore'):
   u=(off[:,0]*prev[:,1]-off[:,1]*prev[:,0])/den
   v=(off[:,0]*d[1]-off[:,1]*d[0])/den
  return d*u[(u>0)&(v>=0)&(v<=1)][0]
 far=np.array([project(d) for d in rim[:,:2]-center])
 pts=[rim.copy()]
 def ring(xy,z,amp):
  q=np.column_stack([xy,np.full(len(xy),z)])
  # Erosion operates in physical space and crosses depth bands continuously.
  a=np.array([[1.73,.84,.61],[-1.18,2.21,1.4],[1.,-1.3,2.16]])
  # Reduce tangential distortion on the shallow rear cap, leaving
  # out-of-plane relief untouched. Adjacent strips must stay ordered.
  amp*=np.array([.32,.32,1.]) if z < -1.08 else 1.
  for j,r in enumerate([1.96,5.2,12.5,23.7]):
   q+=np.sin(q@a*r+j*7.1)*amp*[.051,.028,.014,.007][j]
  return q
 for t in (.22,.42,.6,.74,.84,.92,.972,1):
  xy=(rim[:,:2]*(1-t)+(center+far*.944)*t)
  pts.append(ring(xy,1.11-.074*t**5,t**1.7*.77))
 for s,z in [(.962,.956),(.974,.831),(.987,.68),(1,.49),(1.016,.29),(1.021,.12),(1.026,-.09),(1.03,-.29),(1.026,-.423),(1.014,-.519),(.988,-.639),(.949,-.76),(.901,-.893),(.848,-1.017),(.806,-1.073),(.768,-1.103)]:
  pts.append(ring(center+far*s,z,1.))
 for s in (.713,.644,.563,.464,.362,.26,.16,.08):
  pts.append(ring(center+far*s,-1.11,min(1.,s*4)))
 p=np.vstack(pts);faces=[];size=len(rim)
 for j in range(len(pts)-1):
  for i in range(size):
   a=j*size+i;b=j*size+(i+1)%size;c=b+size;d=a+size
   faces.extend([(a,d,b),(b,d,c)])
 for i in range(size):
  faces.append((len(p),len(p)-size+(i+1)%size,len(p)-size+i))
 save(np.vstack((p,[0,1.353,-1.11])),faces)
rock()
front(True)
def box(extents,center,r,trim_front=False):
 # Six bevel grids share the spherical corner radius and analytic normals.
 p=[];f=[];norm=[];a=np.array(extents)*.5;b=a-r
 for axis in range(3):
  for side in (-1,1):
   i=(axis+1)%3;j=(axis+2)%3
   def grid(k):return np.r_[np.linspace(-a[k],-b[k],6),np.linspace(b[k],a[k],6)]
   line=grid(i);col=grid(j)
   start=len(p)
   for y,w in enumerate(col):
    for x,u in enumerate(line):
     q=np.zeros(3);q[i]=u;q[j]=w;q[axis]=side*a[axis]
     closest=np.clip(q,-b,b)
     normal=q-closest;normal/=np.linalg.norm(normal)
     p.append(center+closest+r*normal);norm.append(normal)
     if x and y:
      if trim_front and axis==2 and side==1 and x==6 and y==6:continue
      t=start+y*len(line)+x;s=t-len(line)
      for fac in [(s-1,s,t),(s-1,t,t-1)]:
       f.append(fac[::side])
 save(p,f,norm)
box((14.9,2.23,1.25),np.array([0,1.89,0]),.077,True)
box((15.4,.57,2.54),np.array([0,.53,0]),.048)
box((16.3,.29,3.65),np.array([0,.146,0]),.044)
fout.close()
