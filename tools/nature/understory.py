"""Offline shrub and ground cover library built from the campus terrain survey.
Requires extract.py to have collected connected components from Blender.
"""
import json, subprocess, random, struct
import os
from pathlib import Path
from math import pi, tau, sin, cos, floor, ceil, sqrt, hypot
from PIL import Image,ImageDraw
import numpy as np

here=Path(__file__).resolve().parent
rng=random.Random(1976)
U=rng.uniform
def tone(c,mul):
 return tuple(int(min(255,v*mul)) for v in c)

def blades(flowers):
 image=Image.new('RGBA',(512,512));d=ImageDraw.Draw(image)
 for i in range(91 if not flowers else 57):
  # Alternating folded ribbons lean away from each tussock's centre.
  x=U(71,441)
  dx=(x-256)*U(.22,.52)+U(-80,80)
  height=U(156,484)*(1-abs(dx)/369)*(.69 if flowers else 1)
  radius=U(2.4,7.5)
  arch=U(.07,.46)*abs(dx)/92
  x1=min(504,max(8,x+dx))
  x2=x+dx*U(-.53,.42)
  color=tone((U(110,158),163,U(58,87)),U(.64,1.13))
  old=None
  for t in range(9):
   u=t/8
   w=radius*(.79+u*.38)*(1-u**3)
   c=x*(1-u)**2+2*u*(1-u)*x2+u**2*x1
   y=511-height*(u+arch*sin(u*pi))
   edge=[(c-w,y),(c,y),(c+w,y)]
   if old:
    for k in range(2):
     d.polygon([old[k],old[k+1],edge[k+1],edge[k]],tone(color,.64+.38*u+.17*k))
   old=edge
 if flowers:
  for k in range(11):
   a=U(-1.2,1.2);x=U(62,450);y=U(53,243);r=U(12,22)
   d.line([(x+33*sin(a),511),(x-22*sin(a),y*.72+130),(x,y)],(134,152,93),4)
   c=(252,246,216) if k%4 else (249,185,60)
   for n in range(13):
    u=a+tau*n/13;scale=U(.58,1.12)
    d.ellipse((x+r*cos(u)-5,y+scale*r*sin(u)-6,x+r*cos(u)+6,y+scale*r*sin(u)+5),tone(c,U(.84,1.19)))
    d.line([(x,y),(x+r*cos(u),y+scale*r*sin(u))],tone(c,.91),6)
   d.ellipse((x-r*.57,y-r*.44,x+r*.57,y+r*.44),(188,117,32))
   d.ellipse((x-r*.5,y-r*.54,x+r*.53,y+r*.32),(249,195,54))
 else:
  # Backlit seed heads and a few pale filaments at the very tips.
  for k in range(8):
   x=U(38,470);y=U(36,151);dx=U(-22,22)
   d.line([(x+2*dx,511),(x+dx,y+110),(x,y)],(179,171,93),2)
   for t in range(14):
    u=t/14;c=x+u*dx
    d.line([(c,y+u*110),(c+(-1)**t*U(3,9),y+u*110-U(9,23))],tone((210,196,112),U(.9,1.18)),3)
 # Low white clover around the feet of the tussocks. Preserve the
 # placement RNG stream so all previous grass and tree positions are stable.
 if not flowers:
  randomizer=random.Random(7522)
  r=randomizer.uniform
  for i in range(21):
   x=r(45,468);y=r(294,434)
   d.line([(x+r(-21,21),511),(x,y)],(98,116,44),2)
   for n in range(3):
    ang=n*tau/3+x*.46
    size=r(13,24);w=r(8,14)
    def pt(a,b):
     return (x+cos(ang)*a-sin(ang)*b,y+(sin(ang)*a+cos(ang)*b)*.68)
    green=(104,151,65)
    for sign in (-1,1):
     d.polygon([pt(0,0),pt(size*.4,w*sign*.72),pt(size*.8,w*sign),pt(size*1.26,w*sign*.7),pt(size*1.31,w*sign*.3),pt(size,0)],tone(green,r(.73,1.16)))
     d.line([pt(size*.46,0),pt(size*.8,w*.91*sign)],tone(green,r(1.1,1.29)),2)
    d.line([pt(0,0),pt(size,0)],(161,183,81),1)
   if i%8==2:
    d.line([(x,y),(x+6,y-37)],(106,139,55),2)
    for m in range(22):
     px=x+6+cos(m*2.4)*9*(1.-m/24)
     py=y-37+sin(m*2.4)*8*(1.-m/24)
     d.ellipse((px-3,py-3,px+3,py+3),tone((248,230,186),r(.83,1.)))
 return image

def build_forms(Mesh,put):
 put(14,blades(False));put(15,blades(True))
 def norm(v):return v/max(.00001,np.linalg.norm(v))
 def polar(angle):return np.array([cos(angle),0,sin(angle)])
 up=np.array([0,1.,0])
 def spray(m,slot,o,d,w,tone,grassy=False):
  k=len(m.v)
  # Twist upright outer shoots. Two extra triangles on the exposed
  # fronds break the flat silhouette at eye level.
  curved=not grassy and d[1]>.62
  for s,f in [(-1,0),(1,0),(-1,1),(1,1)]+([(-1,.5),(1,.5)] if curved else []):
   p=o+w*.5*s+f*d
   crest=1.-abs(2*f-1.)
   if curved:p+=crest*(up*.059 + norm(np.cross(w,d))*(.061+s*.021))
   n=norm(p*(.42 if grassy else .73)+up*(.56 if grassy else .22)+w*s*.48+d*crest*.24)
   uv=((slot%4+.5+s*.5)*.25,(slot//4+1-f)*.25)
   l=min(.99,tone*(.35+.71*f))
   m.v.append((*p,*n,*uv,l*.94,l,l*.96,.31+.42*f))
  m.t.extend(k+i for i in ((0,1,4,4,1,5,4,5,2,2,5,3) if curved else (0,1,2,2,1,3)))
 shrub=Mesh()
 for i in range(29):
  az=2.399963*i+U(-.18,.18)
  f=(i+.5)/29
  axis=polar(az);side=polar(az+.5*pi)
  stem=axis*U(.04,.21)-up*.034
  apex=axis*sqrt(1-f*f)*U(.84,1.06)+up*(.24+.84*f+U(-.08,.08))
  elbow=apex*.36+side*U(-.11,.11)+up*U(.018,.096)
  if i in (3,12,21):
   shrub.tube([stem,elbow,apex*.76],[.014,.008,.003],3)
  else:elbow=stem
  breadth=U(.61,1.01)
  spray(shrub,rng.choice([0,0,3,7,1]),elbow,apex-elbow,side*breadth+up*U(-.18,.18),U(.67,1.))
  if i%3==0:
   spray(shrub,2,elbow,(apex-elbow)*.77+side*U(-.23,.23),norm(np.cross(side,apex-elbow))*.73,U(.72,.97))
 def tussock(slot):
  mesh=Mesh()
  for i in range(3):
   axis=polar(pi*i/3);side=polar(pi*i/3+pi*.5)
   spray(mesh,slot if i<2 else 14,side*.073-up*.112,up*U(.51,.62)+side*.082,axis*.84,U(.84,1.),True)
  return mesh
 from blossom import build_blossom
 from reeds import forms
 return [shrub,tussock(14),tussock(15),build_blossom(Mesh),forms(Mesh)]

def site_data():
 buf=subprocess.check_output(['zstd','-q','-d','-c',here.parents[1]/'game/world/survey.jlu'])
 terrain=np.frombuffer(buf,np.uint8).reshape(4096,6144,2)
 def site(x,y):
  h,s=terrain[round((y+256)*2),round((x+1792)*2)]
  return (int(h)-23)*.0025,int(s)
 def clear(x,y,r):
  if 45-r<x<74+r and 782-r<y<795+r:return False
  return all(site(x+dx*r,y+dy*r)[1]==1 for dx,dy in [(0,0),(1,0),(-1,0),(0,1),(0,-1)])
 cells={};counts=[0,0,0,0,0]
 def add(k,x,y,h,w,d,t,c):
  # Godot 3D multimesh buffer stores three matrix rows and one custom vector.
  # Cell origin remains local for high precision at the far east gate.
  cell=56 if k==1 else 40
  xx=floor(x/cell)*cell+cell//2;zz=floor(-y/cell)*cell+cell//2
  arr=cells.setdefault((k,xx,zz),[])
  a=U(0,tau);v=cos(a);s=sin(a)
  arr.extend([v*w,0,s*d,x-xx,0,t,0,h,-s*w,0,v*d,-y-zz,*c,U(0,6.28)])
  counts[k]+=1
 def clump(x,y,scale,flow=False):
  if not clear(x,y,.12):return
  h,s=site(x,y)
  b=U(.72,1.14);a=U(.79,1.18)
  add(2 if flow else 1,x,y,h-.014,scale*a,scale,scale*U(.58,1.05),(a*b,b,.86*b))
 colors=np.array([[.75,.86,.89],[1.13,1.05,.84],[1.21,.20,.41],[.81,.91,.95],[1.74,.78,.39]])
 for name,tag,n,x,y,h,w,d,t,*axes in json.loads((here/'shrubs.json').read_text()):
  base=colors[tag]*U(.8,1.14)
  if n==8:
   ax,ay,bx,by=axes
   a=ceil(hypot(ax,ay)*2);b=ceil(hypot(bx,by)*2)
   for i in range(a):
    for j in range(b):
     u=(i+.5)/a*2-1;v=(j+.5)/b*2-1
     add(0,x+ax*u+bx*v,y+ay*u+by*v,h-t,.78,.74,t*U(1.9,2.24),base*U(.86,1.12))
   continue
  if name.startswith(('清湖','湖岸')) and y>520:
   if not clear(x,y,.57*max(w,d)):continue
   h=site(x,y)[0]-.032
   # Open pockets through the shrub line preserve the long view over Qing Lake.
   if sin(.43*x-.22*y)+.78*cos(x*.28+y*.19)<-.86:continue
   height=min(1.67,.42+t*.83)
   w=min(1.55,w);d=min(1.36,d)
  else:
   height=t*1.87
   h=max(-.026,h-t-.04)
  add(0,x,y,h,w,d,height,base)
  if name.startswith(('清湖','湖岸','东区')):
   for j in range(10):
    a=U(0,tau);r=U(.51,1.57)
    clump(x+cos(a)*r*w,y+sin(a)*r*d,U(.48,1.1),j==0)
 # Add dense edge tussocks to the sandy transition at both shorelines.
 paths=json.loads((Path(os.environ.get('C', here.parents[2]/'JLU-Campus-Blender'))/'assets/layout.json').read_text())['lines']
 for name in ('清湖南岸','清湖北岸'):
  pts=paths[name][:-1]
  for k in range(3):
   pts=[(x*(1-i)+u*i,y*(1-i)+v*i) for (x,y),(u,v) in zip(pts,pts[1:]+pts[:1]) for i in [.25,.75]]
  cx,cy=np.mean(pts,axis=0)
  for x,y in pts:
   for j in range(74):
    a=U(1.017,1.173)
    clump(cx+(x-cx)*a+U(-1.6,1.6),cy+(y-cy)*a+U(-1.6,1.6),U(.35,1.27),j<4)
 # Radiating tufts under a subset of the tree canopies avoid hard trunk seams.
 sites=np.fromfile(here/'trees.raw','<f4').reshape(-1,8)
 # The original Blender overview used circular accent rows cutting across
 # the actual shore and the shared waterfront path. Only move conflicted
 # lakeside trees, keeping non-waterfront positions and species intact.
 for index,(x,_,z,*_) in enumerate(sites):
  x=float(x);y=-float(z)
  if not 5<x<145 or not 558<y<797:continue
  h,code=site(x,y)
  if code not in (3,6):continue
  is_spawn=abs(x-56.17)<.1 and abs(y-787.51)<.1
  initial=(44.,785.2) if is_spawn else (x,y)
  candidates=[]
  for d in np.arange(0,14 if code==6 else 3.8,.44):
   for a in range(36):
    px=initial[0]+d*cos(tau*a/36);py=initial[1]+d*sin(tau*a/36)
    if not clear(px,py,.83):continue
    if not all(clear(px+u,py+v,.16) for u,v in ((.54,.54),(-.54,.54),(.54,-.54),(-.54,-.54))):continue
    if any(hypot(px-u,py-v)<2 for u,v in [(65,778),(100,767),(45,792),(21,779),(128,749),(132,677)]):continue
    near=(sites[:,0]-px)**2+(sites[:,2]+py)**2
    near[index]=100.
    if np.min(near)<2.76**2:continue
    candidates.append((np.min(near),px,py))
   if candidates:break
  if not candidates:continue
  clearance,xx,yy=max(candidates)
  sites[index,0]=xx;sites[index,2]=-yy
  print('Tree correction',index,round(x,2),round(y,2),'to',round(float(xx),2),round(float(yy),2))
 sites.tofile(here/'adjusted.raw')
 for x,h,z,*_ in sites:
  x=float(x);y=-float(z)
  if not(-1710<x<960 and -221<y<1685):continue
  if not clear(x,y,.06):continue
  for i in range(12 if -55<x<215 and 570<y<855 else 6):
   a=2.4*i+U(-.81,.81);r=U(.15,.91)
   clump(x+cos(a)*r,y+sin(a)*r,U(.33,.92))
 from blossom import borders
 borders(add)
 from reeds import stands
 stands(paths,site,add)
 with open(here/'garden.raw','wb') as out:
  out.write(struct.pack('<I',len(cells)))
  for (k,x,z),arr in sorted(cells.items()):
   out.write(struct.pack('<IffI',k,x,z,len(arr)//16))
   out.write(np.array(arr,dtype='<f4').tobytes())
 print('Shrubs, grass, flowers, zinnia groups, reeds',counts,'batches',len(cells))
