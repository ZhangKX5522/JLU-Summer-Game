"""Compare a baked survey against JLU campus GIS tiles, without distributing imagery.
From the game root, run with a local directory of z3 i_j.jpg map tiles.
Physical clearance is separately checked with check_roads.py and check_network.gd.
"""
import argparse
import csv
import json
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT.parent/'JLU-Campus-Blender/source'))
from geo import tile

BASE='8e665d4adec764b887051d71b56ce11b27e8cfd2'
ORIGIN=np.array(tile(0,0,3))
FRAME=np.linalg.inv(np.array([tile(1,0,3)-ORIGIN,tile(0,1,3)-ORIGIN]))
TOTALS=(1,2,3,4,6)


def unpack(data):
    z=subprocess.check_output(['zstd','-qd','-c'],input=data)
    return np.frombuffer(z,'u1').reshape(4096,6144,2)[:,:,1]


def surface(image,p):
    i,j=np.rint((p+[1792,256])*2).astype(int).T
    return image[j,i]


class GIS:
    def __init__(self,folder):
        self.directory=folder
        self.data={}
        self.used=set()

    def read(self,p):
        uv=np.floor((p-ORIGIN)@FRAME).astype(int)
        key=(uv[:,0]//256)*1024+uv[:,1]//256
        out=np.zeros((len(p),3),np.int16)
        for k in np.unique(key):
            if k not in self.data:
                path=self.directory/('%d_%d.jpg'%divmod(k,1024))
                if not path.is_file():
                    self.data[k]=None
                else:
                    with Image.open(path) as im:
                        self.data[k]=np.array(im.convert('RGB'))
            if self.data[k] is not None:
                self.used.add(str(self.directory/('%d_%d.jpg'%divmod(k,1024))))
                sel=key==k
                x,y=(uv[sel]%256).T
                out[sel]=self.data[k][y,x]
        return out

    def kinds(self,p):
        # A visual QA flag only. Neutral paving, shadows, rooflines and tree
        # crowns on a perspective map cannot be classified as ground truth.
        c=self.read(p)
        r,g,b=c.T
        mid=c.mean(axis=1)
        green=(g-r>5)&(g-b>6)&(g>33)
        dark=(mid>43)&(mid<108)&(np.ptp(c,axis=1)<18)
        return (mid>0)&(mid<238),green,dark


def scan(gis,old,new):
    layers=json.loads((ROOT/'qa/ribbons17.json').read_text())[0]
    for i,(name,z,asphalt,walk,wide) in enumerate(layers):
        n=len(asphalt)//2
        a,b=np.array(asphalt).reshape(2,n,2)
        p=(a+b[::-1])*.5
        normal=a-p
        width=2*np.median(np.linalg.norm(normal,axis=1))
        d=np.r_[0.,np.linalg.norm(np.diff(p,axis=0),axis=1).cumsum()]
        u=np.arange(0,d[-1],1.)
        c=np.stack([np.interp(u,d,t) for t in p.T],axis=1)
        v=np.stack([np.interp(u,d,t) for t in normal.T],axis=1)
        v/=np.linalg.norm(v,axis=1)[:,None]
        valid,green,dark=gis.kinds(c)
        road=surface(new,c)
        blocked=np.isin(road,[1,4,6]).sum()
        # Samples on both sides beyond the pavement, every metre.
        verge=np.concatenate([c+s*(width*.5+3)*v for s in (-1,1)])
        before,after=surface(old,verge),surface(new,verge)
        observed,trees,_=gis.kinds(verge)
        coords=np.floor((c-ORIGIN)@FRAME/256).astype(int)
        tiles=' '.join(sorted({'%d_%d'%tuple(ij) for ij in coords}))
        yield [i,name,round(d[-1],1),round(width,1),len(c),int(valid.sum()),int(dark.sum()),
               int(blocked),int(np.isin(road,[2,3]).sum()),int((after==1).sum()),int((after==3).sum()),
               int((before!=after).sum()),int((observed&trees).sum()),tiles]


def regions(gis,old,new):
    for x in range(-1600,400,100):
        for y in range(-100,1500,100):
            rows=slice((y+256)*2,(y+356)*2)
            cols=slice((x+1792)*2,(x+1892)*2)
            a,b=old[rows,cols],new[rows,cols]
            if np.all(a==1) and np.all(b==1):continue
            c=np.indices((50,50)).reshape(2,-1).T*2+[x+1,y+1]
            ok,green,dark=gis.kinds(c)
            yield [x,y,*[np.sum(b==k)/4 for k in TOTALS],
                   np.sum((a==1)&(b==3))/4,np.sum((a==3)&(b==1))/4,
                   np.sum((a==4)!=(b==4))/4,np.sum((a==6)!=(b==6))/4,
                   int(ok.sum()*4),int(green.sum()*4),int(dark.sum()*4)]


def main():
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument('tiles',type=Path)
    cli.add_argument('--out',type=Path,default=ROOT/'qa/audit24')
    options=cli.parse_args()
    gis=GIS(options.tiles)
    old=unpack(subprocess.check_output(['git','show',BASE+':game/world/survey.jlu'],cwd=ROOT))
    new=unpack((ROOT/'game/world/survey.jlu').read_bytes())
    out=options.out
    out.mkdir(exist_ok=True,parents=True)
    def write(file,head,values):
        with (out/file).open('w',encoding='utf-8',newline='') as f:
            csv.writer(f,lineterminator='\n').writerows([head.split(),*values])
    rows=list(scan(gis,old,new))
    cells=list(regions(gis,old,new))
    write('roads.csv','序号 模型路段 长度m 宽度m 中线点 校图有效点 灰色带点 错误地表点 可通行点 路旁草地点 路旁硬地点 路旁类别变化点 路旁校图植被色点 校图z3图幅',rows)
    write('cells.csv','西向X起点 南向Y起点 草地m² 车道m² 硬地m² 楼盖m² 水面m² 草转硬m² 硬转草m² 楼盖变化m² 水面变化m² 校图有效m² 校图植被色m² 校图灰色带m²',cells)
    assert len(rows)>=64 and all(r[5] and not r[7] for r in rows)
    # Hupan was renovated. Retain the current perimeter, including both brick towers.
    keep=np.s_[2120:2350,3248:3528]
    assert np.array_equal(old[keep]==4,new[keep]==4),'Hupan roof footprint changed'
    # No other district should gain or lose buildings during the road bake.
    r,c=np.nonzero((old==4)!=(new==4))
    assert ((c>=(1792-700)*2)&(c<(1792-100)*2)&(r>=(600+256)*2)&(r<(1000+256)*2)).all()
    assert np.array_equal(old==6,new==6),'Water outline changed'
    print(len(rows),'routes,',len(cells),'regions,',len(gis.used),'map sheets, Hupan roof and water unchanged')


if __name__=='__main__':
    main()
