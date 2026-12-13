"""Flowering cutouts, stems and heads for the arched beds on the west axis.
Site curves and colour bands come from source/refine.py's parterre().
"""
from math import tau,pi,cos,sin
import random
from pathlib import Path
from PIL import Image,ImageDraw
import numpy as np

def build_blossom(Mesh):
 rng=random.Random(1956)
 U=rng.uniform
 image=Image.new("RGBA",(512,512))
 d=ImageDraw.Draw(image)
 # Twenty-three broad rounded petals in two whorls, each petal folded about its rib.
 for ring in range(2):
  n=13-ring*3
  for i in range(n):
   a=tau*(i+.34*ring)/n+U(-.047,.047)
   q=U(.84,1.)*(1.-.24*ring)
   b=U(.89,1.12)*(1.02-ring*.13)
   def pt(x,y):return (round(256+x*cos(a)-y*sin(a)),round(256+x*sin(a)+y*cos(a)))
   for j in range(12):
    t=j/12
    r=42+t*204*q
    u=(j+1)/12
    rr=42+u*204*q
    w=(12+39*sin(t*pi*.75)**.87)*(1.-t**14)
    ww=(12+39*sin(u*pi*.75)**.87)*(1.-u**14)
    for s in (-1,1):
     g=int(min(255,b*(134+127*t)*(1.+s*.075)))
     d.polygon([pt(r,0),pt(r,s*w),pt(rr,s*ww),pt(rr,0)],(g,g,round(g*.934)))
   d.line([pt(60,0),pt(169*q,2),pt(212*q,3)],(241,236,207),3)
 d.ellipse((193,193,319,319),(220,129,35))
 for k in range(491):
  a=k*2.39996;r=61*(k/491)**.5;x=256+cos(a)*r;y=256+sin(a)*r
  v=U(.71,1)
  d.ellipse((x-6,y-6,x+6,y+6),(int(255*v),int((152+r)*v),int(36*v)))
 image.save(Path(__file__).resolve().parent/'lab/nature/zinnia.png')
 m=Mesh()
 up=np.array((0.,1.,0.))
 def quad(origin,right,along,normal,dim,alpha,slot=-1):
  base=len(m.v)
  for side,t in [(-1,0),(1,0),(-1,1),(1,1)]:
   p=origin+right*side*.5+along*t
   uv=((1.+side)*.5,1.-t)
   if slot>=0:uv=((uv[0]+slot%4)*.25,(uv[1]+slot//4)*.25)
   light=dim*(.68+.31*t) if alpha<.95 else dim
   m.v.append((*p,*normal,*uv,light,light,light,alpha))
  m.t.extend(base+j for j in (0,1,2,2,1,3))
 for a,head,h,b,tilt in [(0,.188,1.,.061,.56),(2.63,.157,.88,.118,.86),(4.56,.145,.72,.139,1.04)]:
  forward=np.array([cos(a),0,sin(a)])
  right=np.array([sin(a),0,-cos(a)])
  pos=forward*b+up*h
  # Dark stems support the smaller side shoots as well as the central bloom.
  quad(np.zeros(3),right*.009,pos,up,.83,.81)
  quad(np.zeros(3),forward*.009,pos,up,.83,.81)
  quad(pos*.16,right*.43,pos*.60+forward*.085,up,.95,.87,1)
  normal=up*cos(tilt)+forward*sin(tilt)
  axis=forward*cos(tilt)-up*sin(tilt)
  # Central disk connects exactly to the stem. Raised outer whorl keeps
  # the flower legible from a grazing eye-level view.
  base=len(m.v)
  m.v.append((*pos,*normal,.5,.5,.92,.92,.92,.99))
  for j,(cx,cy) in enumerate(((-.5,-.5),(0,-.5),(.5,-.5),(.5,0),(.5,.5),(0,.5),(-.5,.5),(-.5,0))):
   radial=right*cx+axis*cy
   rim=pos+radial*head+normal*head*(.098+U(-.049,.057))
   n=normal+radial*.34
   n=n/np.linalg.norm(n)
   m.v.append((*rim,*n,cx+.5,cy+.5,1.,1.,1.,.99))
   m.t.extend((base,base+1+j,base+1+(j+1)%8))
 return m

def borders(add):
 rng=random.Random(9281)
 U=rng.uniform
 palette=np.array([(1.12,.61,.068),(1.08,.11,.036),(1.,.96,.89),(.94,.041,.062),(.71,.29,.76)])
 def group(x,y,h,s,count,colors):
  for k in range(count):
   a=U(0,tau);r=U(.04,1.)**.62
   px=x+cos(a)*s*r;py=y+sin(a)*s*r
   if 86.6<py<89.4 and px>12.32:continue
   dim=U(.82,1.21)
   add(3,px,py,h*.32,dim,dim,h*(.79-.22*r*r+U(-.066,.074)),palette[rng.choice(colors)]*U(.81,1.17))
 for sign in (-1,1):
  for j in range(1,95,3):
   y=36+j*.64;x=sign*(10.8+1.1*sin(j*.167))
   for k in range(2):group(x-2.1*k*sign,y,1.036,.84,14,[3,1,3] if k else [0,2,0])
 for j in range(4):
  for i in range(-25,26):
   x=i*.259
   group(x,30.19-j*.51+.034*x*x,.61-j*.047,.24,2,[[3,1],[0,2],[3,4],[2,4]][j])
 for y in (121,146):
  for i in range(116):
   group(12*sin(i*.054),y+3.8*cos(i*.054),1.28,.81,8,[3,3,0])
