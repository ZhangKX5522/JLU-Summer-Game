"""Terraced public entrances to the northern courts, in Blender XY.

Z in the design is a surveyed-world *target*. Subtract the underlying
datum once, per vertex, so lifting the district restores level treads even
where the retaining slope runs obliquely to the pavement.
"""
import numpy as np

import terrace
from terrace import DECK, COUNT, flights

STONE='明志路 · 球场石阶'
PATH='明志路 · 球场门前通道和并行缓坡'
CAP='明志路 · 踏步收边与防滑嵌条'


def apply(root):
    import bpy
    from core import Batch, mat, paving
    from align_routes import curve,frame,ribbon

    stone=Batch(STONE)
    trim=Batch(CAP)
    lanes=Batch(PATH)
    granite=mat('火烧花岗岩 · 球场台阶','c3bcae',.74,0,'d6d5cd',4,.008)
    granite_alt=mat('火烧花岗岩 · 球场错缝板','c6c2b8',.71,0,'d8d6d0',4,.008)
    return_face=mat('灰石 · 球场踢面','827e73',.81)
    riser=mat('灰色磨光石 · 球场侧沿','a49e90',.73)
    slip=mat('灰色磨光石 · 金刚砂防滑带','635e52',.93)
    rim=mat('道路标线 · 球场门前步道镶边','e2d8bf',.80)
    red=mat('北苑 · 红色透水混凝土','bc5d4c',.82,0,'e2796e',26.,.014)
    green=mat('北苑 · 绿色透水混凝土','287a69',.82,0,'499d83',26.,.014)
    for g,n,toe,tread,h,end in flights():
        # Coordinates s (outward), u (across) form a right-handed basis.
        def xy(s,u):
            return g[0]+n[0]*s-n[1]*u,g[1]+n[1]*s+n[0]*u
        def v(s,u,z):
            return (*xy(s,u),z)
        def pad(obj,s0,s1,u0,u1,z,m):
            obj.face([v(s0,u0,z),v(s1,u0,z),v(s1,u1,z),v(s0,u1,z)],m)
        def wall(obj,s,u0,u1,z0,z1,m):
            obj.face([v(s,u0,z0),v(s,u1,z0),v(s,u1,z1),v(s,u0,z1)],m)
        def side(obj,s0,s1,u,z0,z1,m):
            pts=[v(s0,u,z0),v(s0,u,z1),v(s1,u,z1),v(s1,u,z0)]
            obj.face(pts if u>0 else pts[::-1],m)

        # An inset strip covers the full route for grass and planting masks.
        # Subdivide at 0.5 m to keep it below the compensated tread surfaces.
        edges=np.linspace(-.12,end,int(np.ceil(end*2.))+1)
        for s0,s1 in zip(edges,edges[1:]):
            pad(lanes,s0,s1,-1.68,1.68,-.022,paving)
        dz=(DECK-h)/COUNT
        for j in range(COUNT):
            s=toe-j*tread
            z=h+(j+1)*dz
            for i in range(3):
                u=(i-1)*.98
                pad(stone,s-tread,s,u-.49,u+.49,z,granite if (i+j)%2 else granite_alt)
                wall(stone,s,u-.49,u+.49,z-dz,z,return_face)
                for d in [.038,.073]:
                    pad(trim,s-d-.012,s-d,u-.484,u+.484,z+.0025,slip)
            for sign in (-1,1):
                a,b=sorted((1.47*sign,1.66*sign))
                pad(trim,s-tread,s,a,b,z+.058,riser)
                wall(trim,s,a,b,z-dz-.017,z+.058,riser)
                side(trim,s-tread,s,1.66*sign,z-.308,z+.058,riser)
                side(trim,s-tread,s,1.47*sign,z,z+.058,riser)
        # Split both landings into modest slabs. No triangle spans a change
        # of slope bigger than a metre or gets re-split during terrace.fit().
        for start,stop,z in [(-.12,toe-COUNT*tread,DECK),(toe,end,h)]:
            edges=np.linspace(start,stop,int(np.ceil(stop-start))+1)
            for a,b in zip(edges,edges[1:]):
                for i in range(3):
                    u=(i-1)*.98
                    pad(stone,a,b,u-.49,u+.49,z,granite)
                for sign in (-1,1):
                    side(trim,a,b,sign*1.47,z-.26,z,riser)

    # Both paths leave the western apron clear of the court net and posts.
    # The southern branch follows the gentle, 14 m long bank, while the
    # northern ribbon leads between the two buildings towards the dorms.
    for path in [
        [(-253.1,574.5),(-257.,574.5),(-271.7,574.5),(-272.,570.8),(-271.2,568.75)],
        [(-271.7,567.),(-271.2,547.),(-280.,534.),(-282.2,523.35)]
    ]:
        p=curve(path,3.8,.92)
        n,_=frame(p)
        # Adjacent coplanar strips share every boundary vertex. Stacking a
        # stripe across a bend could push it inside the coloured lane.
        for low,high,surf in [(-1.37,-1.29,paving),(-1.29,-.043,red),
                              (-.043,.043,rim),(.043,1.29,green),(1.29,1.37,paving)]:
            ribbon(lanes,p,n,low,high,.09,surf)

    for batch in (stone,trim):
        pts=np.array(batch.v)
        pts[:,2]-=terrace.elevation(pts[:,[0,2,1]]*[1.,1.,-1.])
        batch.v=pts.tolist()
        batch.finish()
    lanes.finish()
    bpy.context.view_layer.update()
