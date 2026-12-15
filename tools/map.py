"""Rasterize street, land and roof geometry into a terrain lookup and player radar."""
from PIL import Image,ImageDraw,ImageFilter
from pathlib import Path
import numpy as np,json
data=np.load('qa/mapdata.npy')
data=data[data[:,7].argsort()]
pt=np.rint((data[:,:6].reshape(-1,3,2)*[1,-1]+[1792,256])*2).astype('i')
shape=6144,4096
# Walls are too narrow to occupy every cell of the walking survey. Reserve
# root clearance separately, so this does not turn the verges into pavement.
from perimeter27 import WALLS
clear=Image.new('L',shape,0)
fence=ImageDraw.Draw(clear)
for chain in WALLS:
 fence.line([(round((x+1792)*2),round((y+256)*2)) for x,y in chain],fill=1,width=5,joint='curve')
Path('qa/fence27.bin').write_bytes(clear.tobytes())
height=Image.new('L',shape,1)
surface=Image.new('L',shape,1)
hl=ImageDraw.Draw(height);sl=ImageDraw.Draw(surface)
for poly,(_,_,_,_,_,_,s,h) in zip(pt,data):
 xy=poly.ravel().tolist()
 if h<.38:
  if s not in (13,7):
   sl.polygon(xy,fill=int(s) if int(s) in [1,2,6] else 3)
   hl.polygon(xy,fill=min(254,round(400*float(h)+23)))
 elif h>3.4:sl.polygon(xy,fill=4)
# A triangle-by-triangle raster can omit a corner where subpixel vertices
# round in opposite directions. Include every half-metre cell intersecting
# the continuous road surface in the no-grass mask. Preserve buildings,
# water, painted lines and already classified kerbs / pedestrian surfaces.
import shapely as sh
# Rasterization can lose a soil-sized pixel between two *contiguous*
# triangles. Check the centres against the original projected mesh, without
# dilating the pavers over real lawn cut-outs or filling a hole by majority.
paved=data[(data[:,7]<.35)&np.isin(data[:,6],[2,3,12])]
xy=paved[:,:6].reshape(-1,3,2)*[1,-1]
tree=sh.STRtree(sh.polygons(xy))
near=surface.point(lambda v:255 if v in (2,3) else 0).filter(ImageFilter.MaxFilter(5))
row,col=np.where((np.asarray(surface)==1)&(np.asarray(near)>0))
hits=0
for start in range(0,len(row),65536):
 j=row[start:start+65536]
 i=col[start:start+65536]
 sample,face=tree.query(sh.points(i*.5-1792,j*.5-256),predicate='intersects')
 for k in face.argsort():
  s=sample[k]
  loc=(int(i[s]),int(j[s]))
  plane=paved[face[k]]
  level=min(254,round(400*float(plane[7])+23))
  if height.getpixel(loc)>level:continue
  sl.point(loc,fill=2 if plane[6]==2 else 3)
  hl.point(loc,fill=level)
 hits+=len(np.unique(sample))
print('Reconciled paving survey centres',hits)
del tree,row,col,xy,paved
road=sh.from_wkb(Path('qa/roads17.wkb').read_bytes())
edge=road.buffer(.354)
sh.prepare(edge)
near=surface.point(lambda v:255 if v==2 else 0).filter(ImageFilter.MaxFilter(5))
row,col=np.where((np.asarray(surface)==1)&(np.asarray(near)>0))
# Avoid allocating a full-campus vector for the geometric check.
for start in range(0,len(row),262144):
 j=row[start:start+262144]
 i=col[start:start+262144]
 inside=sh.contains_xy(edge,i*.5-1792,j*.5-256)
 for u,v in zip(i[inside].tolist(),j[inside].tolist()):
  sl.point((u,v),fill=2)
  hl.point((u,v),fill=42)
del row,col
# Qing Lake channel. Retain two dry crossings and their colliders.
for y0,y1 in [(626.,640.9),(645.25,653.65)]:
 sl.rectangle((round(2*(1792+56.9)),round(2*(y0+256)),round(2*(1792+65.1)),round(2*(y1+256))),fill=6)
# An arched deck is sampled along its full width including the two abutments.
for i in range(-20,21):
 x=2*(1792+61)+i
 z=.176+.132*(1.-(i/20)**2)
 hl.line((x,1794,x,1802),fill=round(400*z+23))
 sl.line((x,1794,x,1802),fill=3)
# Project the small triangles of both circular brick floors as one disc.
for x,y in json.loads(Path('game/street/willows.txt').read_text()):
 u=2*(x+1792)
 v=2*(y+256)
 for i in range(round(u)-7,round(u)+8):
  for j in range(round(v)-7,round(v)+8):
   if (i-u)**2+(j-v)**2<6.48**2:
    sl.point((i,j),fill=3)
    hl.point((i,j),fill=49)
terrain=Image.merge('RGB',(height,surface,height))
# 16 bit unfiltered data is read directly by the motion system.
buf=np.stack([np.asarray(height),np.asarray(surface)],axis=-1).tobytes()
import subprocess
Path('game/world/survey.jlu').write_bytes(subprocess.check_output(['zstd','-q','-7','-c'],input=buf))
palette=np.array([(35,46,48),(46,64,58),(177,178,170),(103,116,112),(82,91,96),(86,106,116),(42,105,127)],'B')
a=np.asarray(surface)
mask=np.asarray(surface.point(lambda t:255 if t==4 else 0).filter(ImageFilter.MaxFilter(5)))>0
rgb=palette[a];rgb[mask & (a!=4)]=[163,168,167]
Image.fromarray(rgb).resize((3072,2048),Image.Resampling.LANCZOS).save('game/ui/plan.png')
Image.fromarray(np.where(a==4,250,0).astype('B')).resize((1536,1024)).filter(ImageFilter.GaussianBlur(2.5)).save('game/world/shade.png')
Image.fromarray(rgb).crop((3510,1800,3880,2200)).save('qa/lake.png')
