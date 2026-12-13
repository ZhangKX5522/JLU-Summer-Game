"""Validate source triangle heights at all corners and centres of new ironwork."""
from collections import defaultdict
from pathlib import Path
import numpy as np
import struct
class Ground:
    def __init__(self,m):
        m=m[(m[:,7]<.35)&(m[:,6]!=13)&(m[:,6]!=7)]
        self.polys=m[:,:6].reshape(-1,3,2).astype(float)
        self.height=m[:,7]
        self.d=np.roll(self.polys,-1,axis=1)-self.polys
        self.grid=defaultdict(list)
        ends=np.floor(self.polys/20).astype(int)
        for k,((x,z),(u,v)) in enumerate(zip(ends.min(1),ends.max(1))):
            for i in range(x,u+1):
                for j in range(z,v+1):self.grid[i,j].append(k)
    def sample(self,p):
        cells={tuple(k) for k in np.floor(p/20.).astype(int)}
        idx=list({i for cell in cells for i in self.grid[cell]})
        d=self.d[idx]
        w=p[:,None,None,:]-self.polys[idx]
        x=w[:,:,:,0]*d[:,:,1]-w[:,:,:,1]*d[:,:,0]
        inside=np.all(x>=0,axis=2)|np.all(x<=0,axis=2)
        return np.max(np.where(inside,self.height[idx],-1.),axis=1)

def check():
    import streets
    ground=Ground(streets.mapdata)
    counts=0
    errors=0
    with open(streets.OUT/"streets.bin","rb") as f:
        num=struct.unpack("<I",f.read(4))[0]
        for i in range(num):
            n,kind=struct.unpack("<II",f.read(8))
            p=np.frombuffer(f.read(n*48),'<f').reshape(-1,4,3)
            normals=np.frombuffer(f.read(n*48),'<f').reshape(-1,4,3)
            f.read(n*32)
            tags=np.frombuffer(f.read(n*32),'<f').reshape(-1,4,2)
            f.read(n*24)
            assert np.isfinite(p).all() and np.isfinite(normals).all()
            if kind:continue
            for polygon in p[tags[:,0,0]<=2]:
                counts+=1
                q=polygon[:,[0,2]]
                top=ground.sample(np.vstack([q,q.mean(0)]))
                expect=polygon[0,1]-.0048
                if (np.abs(top-expect)>.0002).any():
                    if errors<7:print("outliers",q.mean(0),expect,top)
                    errors+=1
    print("Fittings",counts,"sampled positions",counts*5,"mismatches",errors)
    assert errors==0

if __name__=="__main__":
    check()
