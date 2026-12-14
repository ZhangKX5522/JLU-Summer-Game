"""Fine exterior construction on existing roof planes. Coordinates in metres.

Use only the outer edges of exposed flat membrane roofs. A sloped roof,
court, coping or glazed skylight must never receive a second flat parapet.
"""
import json
import math
import numpy as np
import bpy
from core import Batch, mat

def roof_edges(ob):
    m=ob.data
    ids={i for i,x in enumerate(m.materials) if x and
         any(s in x.name for s in ('屋顶防水','防水卷材','屋面水泥','防水屋面','防水层'))}
    if not ids:return
    indices=np.empty(len(m.polygons),np.int32)
    m.polygons.foreach_get('material_index',indices)
    chosen=np.flatnonzero(np.isin(indices,list(ids)))
    tx=np.asarray(ob.matrix_world)
    for idx in chosen:
        f=m.polygons[int(idx)]
        if f.area<44. or len(f.vertices)!=4:continue
        p=np.array([m.vertices[i].co[:] for i in f.vertices])@tx[:3,:3].T+tx[:3,3]
        if p[:,2].min()<6.2 or np.ptp(p[:,2])>.022:continue
        e=np.roll(p,-1,axis=0)-p
        size=np.linalg.norm(e,axis=1)
        if size.min()<4.4 or size.max()>185.:continue
        if abs(e[0]@e[1])>.001*size[0]*size[1]:continue
        if np.cross(e[0],e[1])[2]<=0:continue
        for a,d,w in zip(p,e,size):
            yield a,d,w

def flashings():
    metal=mat('屋面 · 钛锌板收边','878886',.39,.56)
    lid=mat('屋面 · 浅砂岩压盖','b8b5aa',.54,.12)
    felt=mat('屋面 · 深灰防水卷材','514e4b',.9,0,'7f827e',4.,.002)
    b=Batch('校园 · 屋面泛水、压盖和接缝')
    report={}
    for ob in list(bpy.context.scene.objects):
        if ob.type!='MESH' or ob.name.startswith(('树 ·','草叶','校园人物','长椅','足球','篮球','学海街','天河街','致远街','锅炉房','北部 ·')):continue
        runs=[]
        for a,d,w in roof_edges(ob):
            center=a+.5*d
            if not (-1520<center[0]<375 and -40<center[1]<1340):continue
            b.at(*center,math.atan2(d[1],d[0]))
            # Sealed upstand and drip edge. The joints are proud of the cap,
            # kept clear of handrails, air handling plant and roof glazing.
            b.box(0,.089,.094,w,.175,.197,felt)
            b.box(0,.077,.214,w+.048,.232,.051,lid)
            b.box(0,-.04,.172,w+.028,.025,.085,metal)
            for i in range(1,math.ceil(w/4.2)):
                u=w*(i/math.ceil(w/4.2)-.5)
                b.box(u,.077,.245,.037,.242,.018,metal)
            runs.append(float(w))
        if runs:report[ob.name]=[len(runs),round(sum(runs),1)]
    b.finish()
    return report

def littoral():
    # Yan Lake, in the coordinate system of the Mayflower Plaza. Use
    # exactly the original shore to keep the promenade and island intact.
    from east import X,Y,A
    from math import copysign,cos,sin,pi
    from random import Random
    rng=Random(55572)
    b=Batch('晏湖 · 石缝蒲草和水岸花序').at(X,Y,0.,A)
    leaves=[mat('叶脉 · 晏湖%d'%k,c,.82) for k,c in enumerate(('6b7838','687d36','4f622b','728f47','92a950'))]
    heads=mat('叶脉 · 晏湖浅褐穗','b99d57',.84)
    def r(t):return copysign(abs(t)**.42,t)
    # Keep the views from the two promenades open between groups.
    for i in (4,9,14,20,27,31,42,49,54,63,67,76,83,87,96,103,113,120,128,131,138,144):
        for k in range(rng.randint(10,19)):
            a=(i+rng.uniform(-1.65,1.65))*2*pi/148
            x=275+(75-rng.uniform(.3,1.7))*r(cos(a))+.77*sin(13*a)
            y=124+(49-rng.uniform(.3,1.7))*r(sin(a))+1.15*cos(12*a)
            for j in range(9):
                t=rng.random()*2*pi
                u,v=cos(t),sin(t)
                w=rng.uniform(.012,.028)
                h=rng.uniform(.46,1.21)
                a1=(x+w*v,y-w*u,.02)
                a2=(x-w*v,y+w*u,.02)
                mid=(x+.15*u,y+.15*v,h*.64)
                a3=(mid[0]-w*v,mid[1]+w*u,mid[2])
                a4=(mid[0]+w*v,mid[1]-w*u,mid[2])
                tip=(x+.44*u,y+.44*v,h)
                b.geom([a1,a2,a3,a4,tip],[(0,1,2,3),(3,2,4)],rng.choice(leaves))
                if j==1:
                    b.tube(a1,(x+.08*u,y+.08*v,h+.23),.009,leaves[1],4)
                    b.tube((x+.08*u,y+.08*v,h+.22),(x+.11*u,y+.11*v,h+.39),.021,heads,5,.009)
    b.finish()

def tang():
    # Preserve the warm granite of the other east-campus ensembles. The
    # photographed centre block and wings are considerably less saturated.
    palette={
        '东区 | 粉红花岗岩':mat('唐敖庆 | 浅樱花岗岩','cdbeb5',.56,0,'e1d8d3',2.75,.004),
        '东区 | 米色面砖':mat('唐敖庆 | 象牙面砖','dcd9d0',.7,0,'ebece9',3.5,.006),
        '东区 | 外墙涂料':mat('唐敖庆 | 白色外墙','e3e5df',.72,0,'f7f8f5',2.7,.004),
        '东区 | 珍珠灰石材':mat('唐敖庆 | 云灰石材','ced1cf',.57,0,'e4e6e4',3.,.005),
    }
    count=0
    for ob in bpy.context.scene.objects:
        if not ob.name.startswith('唐敖庆楼 | ') or ob.type!='MESH':continue
        for i,m in enumerate(ob.data.materials):
            if m.name.split('.')[0] in palette:
                ob.data.materials[i]=palette[m.name.split('.')[0]]
                count+=1
    assert count>=3,count
    b=Batch('唐敖庆楼 | 窗间遮阳横梃和塔柱百叶').at(-1161.8,874.7,0,math.radians(145.6))
    enamel=mat('唐敖庆 | 银白铝窗框','d7dddf',.32,.32)
    louver=mat('唐敖庆 | 深灰铝合金','404e58',.45,.53)
    for sign in (-1,1):
        x=15.65*sign
        for j in range(11):
            for k in range(1,5):
                b.box(x,-39.17,j*.82+.75+k*.164,1.44,.19,.034,louver)
        for u in (-1,1):
            b.box(x+u*.77,-39.13,5.48,.063,.34,10.68,enamel)
        for k in range(6):
            x=31.27*sign+(k-2.5)*(28.03/6)
            for j in range(7):
                z=7.98+j*3.98+.78
                b.box(x,-27.12,z+1.86,3.63,.09,.059,enamel)
                b.box(x,-27.12,z+.38,3.63,.085,.041,enamel)
    b.finish()

def apply(root):
    tang()
    report=flashings()
    littoral()
    (root/'qa'/'flashing18.json').write_text(json.dumps(report,ensure_ascii=False,indent=2))
    print('Roof groups',len(report),'flashing runs',sum(x[0] for x in report.values()))
