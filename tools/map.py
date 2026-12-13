"""Rasterize street, land and roof geometry into a terrain lookup and player radar."""
from PIL import Image,ImageDraw,ImageFilter
from pathlib import Path
import numpy as np,json
data=np.load('qa/mapdata.npy')
data=data[data[:,7].argsort()]
pt=np.rint((data[:,:6].reshape(-1,3,2)*[1,-1]+[1792,256])*2).astype('i')
shape=6144,4096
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
