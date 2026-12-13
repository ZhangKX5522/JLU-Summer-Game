"""Fit edges of the visible pavements. Candidate transforms are validated again by Jolt."""
import numpy as np, math,subprocess
from pathlib import Path
s=np.frombuffer(subprocess.check_output(['zstd','-d','-q','-c','game/world/survey.jlu']),np.uint8).reshape(4096,6144,2)[:,:,1]
def get(p):
 x,y=np.round((p+[1792,256])*2).astype(int)
 return s[y,x]
r=np.random.default_rng(135)
a=[]
for i in range(26000):
 p=r.uniform([-1365,5],[300,1260])
 if get(p)!=2:continue
 if 30<p[0]<145 and 575<p[1]<795:continue
 if p[1]<162 and abs(p[0])<70:continue
 # local cross-section of street using PCA
 x,y=np.round((p+[1792,256])*2).astype(int)
 coords=np.argwhere(s[y-22:y+23,x-22:x+23]==2)[:,::-1]-22
 eig,axes=np.linalg.eigh(np.cov(coords.T))
 if eig[0]>.37*eig[1]:continue
 v=axes[:,0]*r.choice([-1,1])
 p+=axes[:,0]*np.dot(axes[:,0],coords.mean(0))*.5
 q=p+v*5.6
 if get(q) not in (1,3) or get(p+v*4)!=2:continue
 if any(np.linalg.norm(q-t[:2])<47 for t in a):continue
 bike=r.random()<.47
 # yaw 0 is Blender north-to-south (-Z). left of the bike faces roadway.
 ang=math.atan2(v[0],-v[1]) if not bike else math.atan2(v[1],v[0])
 a.append([*q,ang,int(bike)])
print('roadside candidates',len(a))
for u in [-143,-117,-91,-65,-41,41,65,91,117,143,210,235,275,309]:
 for side in [-1,1]:
  k=math.radians(146.762)
  v=(19.6 if abs(u)<50 else 8.2)*side
  bike=r.random()<.38
  a.append([-1067.797+u*math.cos(k)-v*math.sin(k),1023.844+u*math.sin(k)+v*math.cos(k),k+(math.pi*.5 if bike else math.pi)+(math.pi if side==-1 else 0),int(bike)])
Path('game/street/stops.jlu').write_bytes(np.asarray(a,'<f').tobytes())
