"""Check castings at corners against exact asphalt and pavement triangles."""
import numpy as np,struct
from pathlib import Path
P=Path(__file__).resolve().parent
m=np.load(P.parents[1]/"qa/mapdata.npy")
m=m[(m[:,7]<.35)&(m[:,6]!=13)&(m[:,6]!=7)]
polys=m[:,:6].reshape(-1,3,2)
area=(polys.max(1)[:,0]>-81)&(polys.min(1)[:,0]<81)&(polys.max(1)[:,1]>-180)&(polys.min(1)[:,1]<-7)
polys=polys[area];h=m[area,7]
d=np.roll(polys,-1,axis=1)-polys
with open(P/"stage/road.bin","rb") as f:
 N,I=struct.unpack('<II',f.read(8))
 pts=np.frombuffer(f.read(N*12),'<f').reshape(-1,4,3)
 f.read(N*20)
 tag=np.frombuffer(f.read(N*8),'<f').reshape(-1,4,2)
faults=0
for k in [1,2]:
 p=pts[tag[:,0,0]==k]
 print("Covers" if k==1 else "Grates",len(p))
 for q in p:
  elevation=[]
  for t in [*q,q.mean(0)]:
   w=t[[0,2]]-polys
   x=w[:,:,0]*d[:,:,1]-w[:,:,1]*d[:,:,0]
   inside=np.all(x>=0,axis=1)|np.all(x<=0,axis=1)
   elevation.append(max(h[inside]))
  if np.max(np.abs(np.array(elevation)+.0048-q[0,1]))>.0001:
   print(q.mean(0),elevation)
   faults+=1
print('Failures',faults)
raise SystemExit(1 if faults else 0)
