"""Small-scale ambient occlusion under tree crowns plus debris near pavements."""
from pathlib import Path
from collections import defaultdict
import subprocess,numpy as np,struct
a=np.frombuffer(subprocess.check_output(['zstd','-q','-dc','game/world/survey.jlu']),np.uint8).reshape(4096,6144,2)
source=Path('qa/aligned-trees.raw')
trees=np.fromfile(source if source.exists() else 'tools/nature/trees.raw','<f').reshape((-1,8))
grid=np.zeros((2048,3072),np.float32)
v,u=np.mgrid[-10:11,-10:11]
for x,_,z,sx,sz,sy,angle,species in trees:
 i,j=round(x+1792),round(256-z)
 if min(i,j,3071-i,2047-j)<11:continue
 r=(u+i-1792-x)**2+(v+j-256+z)**2
 crown=.182*np.exp(-r/(.21+11*sx*sy))+.48*np.exp(-r/1.56)
 grid[j-10:j+11,i-10:i+11]+=crown
# Undercarriage contact remains visible in overcast weather. Resolve the
# footprint at 25 cm, then integrate into the metre-scale planting map.
from PIL import Image, ImageDraw
body=np.load('qa/cars38.npy')
mask=Image.new('L',(3072*4,2048*4))
brush=ImageDraw.Draw(mask)
for triangle in np.rint((body+[1792.5,256.5])*4).astype(int):
 brush.polygon(triangle.ravel().tolist(),fill=255)
area=np.asarray(mask.resize((3072,2048),Image.Resampling.BOX),dtype='f')/255
grid=np.maximum(grid,area*.59)
shadow=(np.minimum(grid,.68)*255).astype('u1').tobytes()
Path('game/world/crown.jlu').write_bytes(subprocess.check_output(['zstd','-q','-7','-c'],input=shadow))
rng=np.random.default_rng(8412)
plants=np.repeat(trees[:,[0,2]],26,axis=0)+rng.normal(0,3.45,(len(trees)*26,2))
gather=defaultdict(list)
def emit(rows):
 uv=np.round((rows*[1,-1]+[1792,256])*2).astype('i')
 uv[:,0]=uv[:,0].clip(1,6142);uv[:,1]=uv[:,1].clip(1,4094)
 x,y=uv.T
 h,k=a[y,x].T
 valid=((k==2)|(k==3))&(h>12)&(h<100)
 for xx,yy in [(1,0),(-1,0),(0,-1),(0,1)]:
  valid&=np.abs(a[y+yy,x+xx,0].astype('i')-h)<6
 for (px,pz),height in zip(rows[valid],h[valid]):
  key=int(px//48),int(pz//48)
  t=rng.uniform(0.,2*np.pi)
  v=rng.uniform(.048,.122);c=v*np.cos(t);s=v*np.sin(t)
  tone=rng.uniform(.65,1.0)
  rgb=rng.choice([[.55,.39,.19],[.60,.474,.243],[.407,.405,.189],[.239,.269,.106],[.58,.335,.15]])
  gather[key].append([c,0,-s,px-(key[0]+.5)*48,0,v,0,(int(height)-23)*.0025+.004,s,0,c,pz-(key[1]+.5)*48,*(rgb*tone),1])
emit(plants)
for x in [-22.2,-14.65,14.65,22.2]:
 y=rng.uniform(-96,-27,130)
 emit(np.stack((rng.normal(x,.45,len(y)),y),1))
with open('game/world/litter.jlu','wb') as f:
 f.write(struct.pack('<I',len(gather)))
 for (i,j),buffer in gather.items():
  f.write(struct.pack('<ffi',(i+.5)*48,(j+.5)*48,len(buffer)))
  f.write(np.array(buffer,'<f').tobytes())
print(len(gather),sum(map(len,gather.values())))
