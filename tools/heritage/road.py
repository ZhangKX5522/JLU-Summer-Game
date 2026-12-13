"""Street furnishing. NW asphalt +36 mm, gate entrance +40, cross street +41."""
import numpy as np,struct,math
from pathlib import Path
from PIL import Image,ImageDraw,ImageFilter,ImageFont
import os
P=Path(__file__).resolve().parent/'stage'
rng=np.random.default_rng(345)
# Heightfield atlas of iron castings. Leave gutters for mipmaps.
a=Image.new('L',(1024,768),0)
d=ImageDraw.Draw(a)
def ring(r,c,cx=365,cy=384):d.ellipse((cx-r,cy-r,cx+r,cy+r),fill=c)
for r,c in [(350,78),(344,105),(332,112),(325,24),(320,3),(312,96),(304,195),(298,61),(290,110),(284,83)]:ring(r,c)
for j in range(-13,14):
 for i in range(-13,14):
  x=i*36+(j%2)*18;y=j*26
  if math.hypot(x,y)>268:continue
  d.polygon([(365+x+u,384+y+v) for u,v in [(0,-14),(17,0),(0,14),(-17,0)]],fill=167)
  d.polygon([(365+x+u,384+y+v) for u,v in [(0,-7),(10,0),(0,7),(-10,0)]],fill=108)
for r,c in [(161,38),(156,159),(149,80),(140,114),(134,81),(121,117)]:ring(r,c)
font=ImageFont.truetype(os.environ.get("JLU_SERIF","/System/Library/Fonts/Supplemental/Times New Roman.ttf"),72)
for label,yy,h in [('JLU',364,145),('1946',428,71)]:
 ff=font.font_variant(size=h//2)
 d.text((365,yy),label,font=ff,anchor='mm',fill=214)
for s in [-1,1]:
 ring(20,182,365+s*246);ring(13,9,365+s*246)
for i in range(7):
 u=2.*math.pi*i/7
 ring(8,166,365+336*math.cos(u),384+336*math.sin(u))
d.rounded_rectangle((754,161,1013,606),radius=9,fill=105)
d.rounded_rectangle((764,172,1003,595),radius=7,fill=21)
d.rounded_rectangle((770,179,997,588),radius=6,fill=132)
for j in range(15):
 for x in [781,893]:
  y=193+26*j
  d.rounded_rectangle((x,y,x+91,y+14),radius=6,fill=3)
for x in [781,985]:
 for y in [186,580]:
  ring(5,177,x,y)
a=np.array(a.filter(ImageFilter.GaussianBlur(1.1)),dtype=float)/255.
dy,dx=np.gradient(a)
t=np.clip(np.stack((a,.5-5.4*dx,.5-5.4*dy),-1),0,1)
Image.fromarray(np.uint8(255*t)).save(P/'iron.png')
verts=[];norm=[];uv=[];tag=[];indices=[]
def quad(points,N,tex,cat,val):
 k=len(verts)
 verts.extend(points)
 norm.extend([N]*4)
 tag.extend([(cat,val)]*4)
 uv.extend(tex)
 indices.extend((k,k+2,k+1,k,k+3,k+2))
def iron(x,z,level,drain=False,turn=0):
 if drain:w,h,u,v,a,b=.449,.762,753,160,1015,608
 else:w,h,u,v,a,b=.786,.786,12,31,718,737
 c=math.cos(turn);s=math.sin(turn)
 pts=[];tex=[]
 for i,j in [(-1,1),(1,1),(1,-1),(-1,-1)]:
  X=w*i*.5;Z=h*j*.5
  pts.append((x+c*X+s*Z,level+.0048,z-s*X+c*Z))
  tex.append(((u if i<0 else a)/1024,(v if j<0 else b)/768))
 quad(pts,(0,1,0),tex,2 if drain else 1,turn)
def kerb(x,z,l,w,top,base):
 # Physical chamfer and fine V groove between consecutive blocks.
 d=.009
 t=.006
 sections=[(w,l,base),(w,l,top-d),(w-t,l-t,top-.002),(w-d,l-d,top)]
 def corners(w,h,y):return [(x-w,y,z+h),(x+w,y,z+h),(x+w,y,z-h),(x-w,y,z-h)]
 blocks=[corners(*item) for item in sections]
 shade=rng.uniform(.85,1.125)
 for a,b in zip(blocks,blocks[1:]):
  for i in range(4):
   j=(i+1)%4
   p=np.array([a[i],a[j],b[j],b[i]])
   n=np.cross(p[1]-p[0],p[2]-p[0]);n/=np.linalg.norm(n)
   quad(p,n,[(0,0),(1,0),(1,1),(0,1)],0,shade)
 quad(blocks[-1],(0,1,0),[(0,0),(1,0),(1,1),(0,1)],0,shade)
for s in [1,-1]:
 for j in range(76):
  kerb(13.929*s,-23.5-j,.498,.121,.1815+rng.uniform(-.0011,.0011),.022)
 for j in range(10):
  kerb(23.035*s,-9.7-j*1.31,.652,.118,.106,-.071)
 for t in [30.2,48.2,66.2,84.2,96.2]:
  iron(14.327*s,-t,.036,True)
 for t in [36.8,78.6]:
  iron(22.197*s,-t,.036,True)
 for x in [9.2,29.2,49.2]:
  iron(x*s,-108.67,.041,True,math.pi*.5)
 for x,z in [(16.62,11.1),(19.75,38.4),(16.27,62.4),(20.38,79.6),(16.65,90.92)]:
  iron(s*x,-z+s*1.12,.036,False,rng.uniform(-.45,.45))
 for x in [7.1,38.4,68.2]:
  iron(x*s,-103.5+.84*s,.041,False,rng.uniform(0,6))
 for x,z in [(16.9,119.2),(31.2,133.3),(16.9,162.47)]:
  iron(x*s,-z,.062,False,rng.uniform(.0,.5))
with open(P/'road.bin','wb') as fp:
 fp.write(struct.pack('<II',len(verts),len(indices)))
 for array in [verts,norm,uv,tag]:fp.write(np.asarray(array,dtype='<f').tobytes())
 fp.write(np.asarray(indices,dtype='<i').tobytes())
print('Road',len(verts),len(indices)//3)
