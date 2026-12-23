"""Index the actual outdoor walking faces. All heights are pre-grade except
for the inverse-graded treads on the Mingzhi embankment. Never turn the
vertical sides of stacked tread boxes into walls across the stairs.
"""
from collections import defaultdict,Counter
import numpy as np
import struct, zlib, json
import terrace

class Walking:
    def __init__(self):
        self.tri=[]
        self.names=Counter()

    def add(self,name,vs,kind):
        if not len(vs):return
        p=vs.astype('f',copy=True)
        if kind==6:terrace.lift(p)
        t=p[:,:,[0,2,1]]
        self.tri.append(np.column_stack((t.reshape(-1,9),np.full(len(t),kind,'f'))))
        self.names[name]+=len(p)

    def standard(self,name,vs,norm,mi,mesh,f,solid):
        # Select only the top faces of the landing and step boxes. Geometric
        # dimensions keep window benches and horizontal wall bands out.
        h=vs[:,:,1].mean(1)
        flat=(norm[:,1]>.995)&(h>.095)&(h<5.42)
        if not flat.any():return
        i=np.flatnonzero(flat)
        pts=vs[i]
        sizes=np.sort(np.linalg.norm(pts-pts[:,[1,2,0]],axis=-1),axis=1)
        d,w=sizes[:,0],sizes[:,1]
        z=h[i]
        def mat(*prefix):
            return np.array([m.name.startswith(prefix) for m in mesh.materials])[mi[i]]
        def width(*ws):
            return np.logical_or.reduce([abs(w-a)<.025 for a in ws])
        m=np.zeros(len(i),bool)
        if name.startswith('宋治平体育馆 · 双端'):
            m=(width(9.91,10.98,10.176,23.85,17.5)&(d>.5)&(z<4.83))
        elif name.startswith('中心体育馆 ·'):
            m=width(16.87,18,30.3)&(d>.30)&mat('灰石压顶','灰白花岗岩')
        elif name.startswith('外语楼 ·'):
            m=(w>=13.4)&(w<14.9)&(d>3.8)&(d<6.12)&(z<1.2)
        elif name.startswith('麦克德尔米德'):
            m=(w>38.6)&(w<42.1)&(d>30.7)&(d<34.1)&(z<1.25)
        elif name.startswith('湖畔餐厅 ·'):
            m=width(15.55,44)&(d>1.)&(z<.86)
        elif name.startswith(('基础园餐厅','鸿鹄餐厅','翔远餐厅','鹏程餐厅')):
            m=width(11.22,9.02)&(d>.3)&(z<.37)
            if name.startswith(('基础园餐厅','鸿鹄餐厅')):
                m|=width(10.70,8.72,3.28,5.64)&(d>.3)&(z<.37)&mat('灰石压顶','灰白花岗岩')
        elif name.startswith(('匡亚明楼','王湘浩楼','吕振羽楼','东荣大厦','第三教学楼')):
            m=mat('匡亚明楼 ·')&(d>.3)&(d<1.)&(w>4)&(z<5.2)
            if name.startswith("匡亚明楼"):m|=width(19.4)&(abs(d-4.36)<.01)&(abs(z-5.15)<.01)
        elif name.startswith('南苑 ·'):
            m=mat('水泥面')&width(6.13)&(z<.46)
        elif name.startswith(('中区 ·','东门南侧')):
            m=width(5.)&mat('灰石压顶')&(z<.5)
        elif name.startswith('萃文楼'):
            m=mat('灰石压顶')&(z<.4)&(w>10.)
        elif name.startswith('晨园'):
            m=mat('灰白花岗岩')&(z<.24)&(w>4.)
        elif name.startswith('李四光楼'):
            m=width(10.11)&(z<.30)
        elif name.startswith(('前进大街 · 八孔','北门 · 修正')):
            m=mat('灰石压顶')&(d>=7.5)&(w<=18.02)&(z<.8)
        elif name.startswith(('中心图书馆 |','日新楼','逸夫教学楼 |','逸夫图书馆 |','唐敖庆楼 |','东门湖畔','学海街 |','火炬路 |','天河街 |','励志路 |','创新路 |')):
            # Side.entrance(): 16 cm risers, 34 cm runs and stone landings.
            m=(abs(z/.16-np.rint(z/.16))<.003)&(w>4.5)&(w<22.)&(d>.32)&(d<4.1)
            m&=mat("灰白花岗岩","东区 | 珍珠灰石材","唐敖庆 | 云灰石材","逸夫 · 乳白色外墙")
        if not m.any():return
        ids=i[m]
        self.add(name,vs[ids],5)
        # Original Batch.box extrusions have separate vertex sets. Only
        # their own side walls share top vertices, never doors or rails.
        at=np.zeros(len(mesh.vertices),bool)
        at[f[ids]]=True
        solid[at[f].any(1)]=False
        return ids

    def write(self,root):
        a=np.concatenate(self.tri)
        t=a[:,:9].reshape(-1,3,3)
        d,e=(t[:,1:]-t[:,:1]).transpose(1,0,2)
        keep=abs(d[:,0]*e[:,1]-d[:,1]*e[:,0])>1e-6
        a=a[keep]
        assert np.isfinite(a).all()
        t=a[:,:9].reshape(-1,3,3)
        bins=defaultdict(list)
        low=np.floor((t[:,:,:2].min(1)-.0002)/4).astype(int)
        high=np.floor((t[:,:,:2].max(1)+.0002)/4).astype(int)
        for i,((x,z),(u,v)) in enumerate(zip(low,high)):
            for k in range(x,u+1):
                for j in range(z,v+1):bins[k*2048+j].append(i)
        keys=sorted(bins)
        offsets=np.r_[0,np.cumsum([len(bins[k]) for k in keys])]
        order=[i for k in keys for i in bins[k]]
        buf=struct.pack('<III',len(keys),len(order),len(a))
        for arr in [keys,offsets,order]:buf+=np.asarray(arr,'<i').tobytes()
        buf+=a.astype('<f').tobytes()
        (root/'game/world/footways.jlu').write_bytes(struct.pack('<I',len(buf))+zlib.compress(buf,8))
        np.save(root/'qa/footways.npy',a)
        (root/'qa/steps17.json').write_text(json.dumps(self.names,indent=2,ensure_ascii=False))
        print('Walking faces',len(a),'cells',len(keys),'tread batches',len(self.names))
