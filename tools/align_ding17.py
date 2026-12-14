"""Dingxin forecourts, Blender XY metres. See references/ding17.md.

Keep direct, named walk surfaces. The same triangles used for rendering
are the source for the two flights, kerb-level landings and driving arcs.
"""
from math import sin, cos, pi, hypot
from random import Random
import zlib
from base64 import b64decode
import bpy
import numpy as np
from core import Batch, mat, line, asphalt, plinth, paving, soil, bark, leaves
from align_routes import strip_mesh

MAIN=('鼎新 · 北门入口','鼎新 · 南门入口')
GATE='西北门 · 硅谷大街'
LIB='鼎新 · 图书馆东入口'
ENTRY='鼎新门廊 · '
DECK=ENTRY+'踏步与平台'
ARC=ENTRY+'双弧车行坡面'
WALL=ENTRY+'护墙'
TOP=3.30
BASE=.075

def is_entry(name):
    return name.startswith(MAIN+(GATE,LIB,ENTRY))

def flag(vs):
    return (abs(vs[:,:,0])<=8.51).all(1) & (abs(vs[:,:,2]+136.)<=3.01).all(1) & (vs[:,:,1].max(1)<.64)

def walkable(name,vs,norm,mi,mesh):
    upward=norm[:,1]>.94
    if name.startswith(GATE):
        return upward & flag(vs)
    if name.startswith(LIB):
        height=vs[:,:,1].mean(1)
        return upward & ((abs(height-.159)<.001)|(abs(height-.273)<.001))
    return upward & name.startswith((DECK,ARC))

def solid(name,vs,norm,mi,mesh,mask):
    if name.startswith(GATE):
        return mask & ~flag(vs)
    if name.startswith((LIB,)+MAIN):
        # Door jambs, glazing and square piers remain solid.
        return mask
    if name.startswith(WALL):
        return abs(norm[:,1])<.1
    return np.zeros_like(mask)

# 48 x 48 planting masks. Noto Sans SC 850 (OFL), cropped and thresholded
# at 121/255 in reading order 求实创新 / 励志图强, most significant bit first.
MOTTO=(
    b'eNqN1j9u3DgUBvCnVbBMYZgpUwRhjrCli93QR9kjpExhDBW42CbYOcLcZEeGiyl1BGvgIqU5mGIZmOHb76PsGRte'
    b'OyPDPwgUxb/vUSNixg8iYuPnaqEb7eBWR5ZUR9/z3vVeceWXZU2Ryaazse3a3qa2N6NNJtpos034yy6ZbIuPbYFj'
    b'o1a1F9pJgCJnTjGek8Am36gmkVZvoNVvKPG6xVPVrUqjutHe6IDROp3HkEKx0ZeQMWYN7BM92Giy43iSs5hVPDLw'
    b'T6FsebKvdjRLvU6J4VNxk9PsEjvHVQ7yFdaiqK26ywz9loZbKO6WndktbNpr2F5cQhPPuZqZQ7Flb5sNepdU/Vx9'
    b'Yx6P59kLtTjHRv/mtHTB7VWHRkPx2jWag2LNkuMNNkVRKL64wnE49NEky/c/HU+r006ilSAcwr3c/FAXKYjLTQ5o'
    b'pKo06BeoepFDo36dQ1vcJgfEA7TZfM8B0fEjhxDbaSC4R4ywHHudGR/re9unJvuijt6y9/b7I7/wKZYIIjJorpad'
    b'uZYgylWbnYEi5jCjGDLm2HvuiSBrfq3rM8N/j5VgHEEfxSPKEvLF1axZ1PuFMr8WRWhf7aTtEbRiq2Y9mXaGWoeq'
    b'Pqf4zk3OI/0rovyh/v9ETfjaf4V2+Q90y+IN9NAvl9Qv1MRQnfn5zMTf/ddi4jvfwVYb2GDDqZzBIicmYgXfmrjP'
    b'qiKT2E2cP+4Qe9bfabmMevNTV6MgfoaH6lhdP+vMDd/WCa4mr+mwdz5cxplbDKu9c+gX82EsfnnnFUS09tDpRcEK'
    b'6zLTRWYMuTw7048uvT8p71189Zsc2VHurv1Z+pyhZv0hvtyOYZ1oDxD1u3oS9jXKawtTxLt6jg0qp8fuWs97e7XW'
    b'+WhvRrUj1vwjzuOr8Z2hr03yV6NcJ48zCFlQDbQEG5sfhZ+CrJ6WY5p+wRDTKTKHQ5D6uTj4Kkw8yAOwNFW0k7QY'
    b'HpnFVn011MTGGZjqRy2ipOio5Q/0qOUtcomtlamF/u6tXT91qbMrLDtnayGdafl091bV0LabQVOOKD5xdQydFoY4'
    b'R0hRk4ofeXDb8cCZSp0pDbpSHX/qiEx0j0T5pKt6fWqPJH5oYCKm2YsGHVabR+q93IwHintqbzZRXGf+5elktmkv'
    b'nvolf3sE6hRiOf1ebpIafsfC9NWsyfXhP1FOSqM='
)

def expose_portico():
    # The two porticos currently share the same local, unscaled mesh.
    # Retain the original lettering, the painted soffit and six columns.
    north=bpy.data.objects[MAIN[0]+' · 六柱门廊和花岗岩台阶']
    south=bpy.data.objects[MAIN[1]+' · 六柱门廊和花岗岩台阶']
    assert north.data==south.data
    def obsolete(f,m):
        if any(v.co.z>4.11 for v in f.verts):return False
        return (f.calc_center_median().y < -29.85 or
                any(abs(v.co.x)>12.1 for v in f.verts))
    strip_mesh(north,obsolete)
    # Thin lawn mats previously crossed the reading-room walls. Replace
    # their exposed ends with a perimeter apron and the real plaza.
    old=bpy.data.objects['校园路网 · 透水路面与标线']
    def underlay(f,m):
        p=f.calc_center_median()
        return ((m.startswith('修剪的草地') and abs(p.x)<120 and 190<p.y<300) or
                (m.startswith('火烧花岗岩') and abs(p.x)<.1 and abs(p.y-275)<.1))
    strip_mesh(old,underlay)

def finish(b):
    obj=b.finish()
    obj['area']='02 · 鼎新楼'
    return obj

def wall(b,p,q,low,high,m):
    """A vertical cladding panel, also a continuous capsule guard."""
    b.face([(*p,low[0]),(*q,low[1]),(*q,high[1]),(*p,high[0])],m)

def facing(b,points,m):
    # Winding remains outward after reflection across the central axis.
    a,c,d=points[:3]
    area=(c[0]-a[0])*(d[1]-a[1])-(d[0]-a[0])*(c[1]-a[1])
    b.face(points if area>0 else points[::-1],m)

def gardens(s,detail,guards,stone,cap):
    """Two sloped mosaiculture panels on the flag court, north only."""
    glyphs=np.unpackbits(np.frombuffer(zlib.decompress(b64decode(MOTTO)),'B')).reshape(8,48,48)
    def surface(d):return .83+(39.5-d)*.307
    def plot(left,right,d0,d1,h,paint):
        facing(detail,[(s*x,213-d,surface(d)+h) for x,d in
                       ((left,d0),(right,d0),(right,d1),(left,d1))],paint)
    hedge=mat('五色草 · 黄绿底','8b943c',.95,0,'72802c',4.5,.026)
    purple=mat('五色草 · 红苋','681f24',.91,0,'98342a',5.5,.023)
    plot(7.25,13.5,30.2,39.5,.0,hedge)
    for k in range(4):
        for row,pixels in enumerate(glyphs[k+4*(s>0)]):
            a=30.44+2.23*k+2.0*row/48.
            edges=np.flatnonzero(np.diff(np.r_[0,pixels,0]))
            for u,v in edges.reshape(-1,2):
                x0,x1=sorted((s*10.39+(i-24)*.079 for i in (u,v)))
                plot(*sorted([x0*s,x1*s]),a,a+.042,.025,purple)
    for x,extent in ((13.50,.52),(6.56,.69)):
        a=(s*x,213-39.5)
        c=(s*x,213-30.2)
        for u in [x,x+extent]:
            wall(guards,(s*u,a[1]),(s*u,c[1]),(-.08,-.08),
                 (surface(39.5)+.11,surface(30.2)+.11),stone)
        plot(x-.053,x+extent+.053,30.2,39.5,.115,cap)
    guards.box(s*10.29,173.27,.422,7.46,.46,.938,stone)
    detail.box(s*10.29,173.27,.925,7.52,.53,.086,cap)
    for j in range(11):
        detail.box(s*(6.64+j*.73),173.033,.46,.012,.017,.789,plinth)
    guards.box(s*10.29,182.94,1.83,7.46,.28,3.66,stone)
    detail.box(s*10.29,182.94,3.71,7.56,.36,.11,cap)

def stairs(deck,detail,guards,stone,cap):
    granite=mat('火烧花岗岩 · 鼎新踏面','a8a397',.75,0,'d7d0bb',3.2,.008)
    reveal=mat('踏面 · 防滑刻痕','6a665c',.83)
    lens=mat('踏面 · 内嵌门灯','f0d79e',.45)
    for side,w,bottom in ((-1,6.56,.115),(1,9.30,BASE)):
        def y(d):return 213+side*d
        deck.flat(0,y(25.1),TOP,26.7,10.2,granite)
        for j in range(22):
            # Build the mid-landing into tread 11. No hidden full-height
            # riser boxes inside the run or at the junction with the deck.
            a=39.50-j*.38-(.94 if j>=11 else 0.)
            length=.38+(.94 if j==10 else 0.)
            h=(TOP-bottom)/22
            z=bottom+(j+1)*h
            deck.flat(0,y(a-length/2),z,2*w,length,granite)
            wall(detail,(-side*w,y(a)),(side*w,y(a)),(z-h,z-h),(z,z),stone)
            detail.box(0,y(a-.014),z-.024,2*w,.054,.044,cap)
            for t in (.073,.119):
                detail.flat(0,y(a-t),z+.004,2*w-.036,.018,reveal)
            for k in range(-7,8):
                x=(k+(j%2)*.5)*1.35
                if abs(x)<w-.075:
                    detail.flat(x,y(a-length/2),z+.003,.013,length-.006,reveal)
            for s in (-1,1):
                if j%4==1:
                    detail.box(s*(w-.015),y(a-.175),z+.214,.053,.223,.106,reveal)
                    detail.box(s*(w-.045),y(a-.175),z+.219,.017,.186,.034,lens)
        if side==-1:
            for s in (-1,1):
                gardens(s,detail,guards,stone,cap)
                guards.box(s*13.30,y(25.1),1.855,.43,10.2,3.82,stone)
                detail.box(s*13.30,y(25.1),3.946,.53,10.26,.362,cap)
            continue
        # The south staircase has wider solid cheeks, with three changes
        # of slope in the coping. The car port opens out on both sides.
        for s in (-1,1):
            for low,high in ((20.,22.29),(27.39,30.20)):
                guards.box(s*13.17,y((low+high)/2),1.85,.36,high-low,3.86,stone)
                detail.box(s*13.17,y((low+high)/2),3.824,.42,high-low,.096,cap)
            guards.box(s*(13.35+w)*.5,y(30.02),1.815,13.35-w,.36,3.73,stone)
            detail.box(s*(13.35+w)*.5,y(30.02),3.735,13.35-w,.435,.115,cap)
            steps=[(39.5,.53),(35.32,2.11),(34.38,2.11),(30.2,3.68)]
            for (a,z),(c,h) in zip(steps,steps[1:]):
                for x in (w,w+.65):
                    wall(guards,(s*x,y(a)),(s*x,y(c)),(-.064,-.064),(z,h),stone)
                facing(detail,[(s*x,y(d),e+.005) for x,d,e in
                    ((w-.035,a,z),(w+.685,a,z),(w+.685,c,h),(w-.035,c,h))],cap)
            guards.box(s*(w+.325),y(39.56),.259,.657,.14,.541,stone)
            detail.box(s*(w+.325),y(39.56),.54,.701,.172,.031,cap)

def ramps(arcs,detail,guards,stone,cap):
    """Offset a quarter ellipse along its true normals for constant width.

    Heights follow distance travelled. Ease the first and last 10 percent
    so the driver reaches a level surface at both ends of the curve.
    """
    road=mat('火烧花岗岩 · 防滑车面','a19e92',.82,0,'c9c9bc',2.45,.021)
    grate=mat('排水槽 · 铸铁缝','716b62',.67,.32)
    def station(t):
        return (13.35+34*sin(t),237.84+16.2*(1-cos(t)))
    ts=np.linspace(0.,pi/2,73)
    xy=np.array([station(t) for t in ts])
    distances=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(xy,axis=0),axis=1))]
    lengths=distances/distances[-1]
    heights=TOP-(TOP-BASE)*np.where(lengths<.1,5*lengths**2,
                  np.where(lengths>.9,.9-5*(1-lengths)**2,lengths-.05))/.9
    for s in (-1,1):
        def pt(k,offset,rise=0.):
            x,y=xy[k]
            a,b=16.2*sin(ts[k]),-34*cos(ts[k])
            length=hypot(a,b)
            return (s*(x+offset*a/length),y+offset*b/length,heights[k]+rise)
        for k in range(len(ts)-1):
            def strip(b,l,r,up,m):
                facing(b,[pt(k,l,up),pt(k,r,up),pt(k+1,r,up),pt(k+1,l,up)],m)
            strip(arcs,-2.55,2.55,0,road)
            for sign in (-1,1):
                x=2.55*sign
                strip(detail,x-sign*.204,x-sign*.120,.009,plinth)
                strip(detail,x-sign*.251,x-sign*.211,.009,grate)
                for off in (x,x+sign*.36):
                    p,q=pt(k,off),pt(k+1,off)
                    wall(guards,p[:2],q[:2],(-.085,-.085),(p[2]+.49,q[2]+.49),stone)
                strip(detail,x-sign*.032,x+sign*.392,.586,cap)
                for off in (x-sign*.032,x+sign*.392):
                    detail.face([pt(k,off,.479),pt(k+1,off,.479),pt(k+1,off,.586),pt(k,off,.586)],cap)
                if k%3==0:
                    for off in (x-sign*.009,x+sign*.369):
                        detail.face([pt(k,off,.023),pt(k+1,off,.023),pt(k+1,off,.035),pt(k,off,.035)],grate)
        for sign in (-1,1):
            # Rounded limestone end posts at plaza level, outside the lane.
            x,y,z=pt(-1,2.86*sign)
            guards.tube((x,y,-.034),(x,y,z+.51),.31,stone,24)
            detail.tube((x,y,z+.51),(x,y,z+.592),.347,cap,24)
            detail.tube((x,y,z+.592),(x,y,z+.613),.34,plinth,24,.303)


def forecourts():
    b=Batch('鼎新楼 · 南广场和东翼石材铺地')
    edge=mat('广场 · 深灰嵌带','79746e',.79,0,'99978f',2.8,.007)
    deck=mat('广场 · 鼎新浅灰铺地','a59e91',.82,0,'c5c3bb',2.4,.01)
    # Remove grass between the eastern entrance and the line of tree
    # grates. Extend the hardstanding all the way to the reading rooms.
    b.flat(0,226,.029,260,152,paving)
    b.flat(0,274.75,BASE,135,85.5,deck)
    b.flat(-111.75,223.9,.062,56.5,39.8,deck)
    for s in (-1,1):
        b.flat(s*57.5,221.2,.055,9.35,125,paving)
        b.flat(s*66.1,286,.084,.47,60.2,edge)
        b.flat(s*54.3,286,.084,.16,60.2,edge)
        b.flat(s*48.,286,.084,.45,60.2,edge)
        b.flat(s*52.,286,.084,.13,60.2,edge)
    for y in (256.,315.87):
        b.flat(0,y,.086,132.68,.26,edge)
    # The stone expanse stops at the north kerb of Dingxin South Road.
    # Keep yard, road, lawn paths and the two tree seats distinct.
    for x in (-133.,-125.,-117.,-109.):
        for s in (-1,1):
            y=223.9+3.72*s
            b.flat(x,y,.079,1.86,1.86,soil)
            for k in (-1.,1.):
                b.box(x+.87*k,y,.099,.125,1.855,.055,edge)
                b.box(x,y+.87*k,.099,1.68,.125,.055,edge)
                for j in range(16):
                    b.box(x+.57*k,y+.1*j-.75,.097,.462,.054,.032,edge)
    # The asphalt lane below the flagpole stair is distinct from the
    # warm slab apron. Mark only the edge beside the stair, with returns.
    b.flat(0,164.1,.097,114.,16.6,asphalt)
    b.flat(0,172.98,.115,28.72,1.27,paving)
    b.box(0,172.325,.043,28.72,.135,.142,plinth)
    b.flat(0,172.04,.105,28.95,.108,line)
    for s in (-1,1):
        b.flat(s*34.9,181.9,.095,40.88,19.25,asphalt)
        b.flat(s*14.54,181.8,.104,.112,19.45,line)
        b.flat(s*14.19,181.9,.114,.355,19.26,paving)
    finish(b)

def gardens_south(guards):
    """A clipped low hedge and distinct, layered evergreen crowns."""
    rng=Random(17716)
    b=Batch('鼎新南广场 · 弧道间松柏和绿篱')
    leaf=[mat('鼎新 · 常绿乔木'+str(i),c,.86,0,d,6,.038)
          for i,(c,d) in enumerate([('252f1c','52653a'),('344827','657e42'),('40512a','758649')])]
    def spray(x,y,z,r,h,a,m):
        # Irregular tapered clusters of needles. The broken silhouette
        # keeps gaps between the boughs in oblique backlight.
        ring=[]
        tips=[]
        for j in range(9):
            angle=a+j*2*pi/9
            radius=r*rng.uniform(.53,1.23)
            ring.append((x+radius*cos(angle),y+radius*sin(angle),z+h*rng.uniform(-.35,.19)))
            tips.append((x+.54*radius*cos(angle+.26),y+.54*radius*sin(angle+.26),z+h*rng.uniform(.24,.82)))
        verts=ring+tips+[(x+r*.12,y-r*.18,z+h*.86),(x,y,z-.46*h)]
        b.geom(verts,[(i,(i+1)%9,(i+1)%9+9,i+9) for i in range(9)]+
               [(i+9,(i+1)%9+9,18) for i in range(9)]+[((i+1)%9,i,19) for i in range(9)],m)
    def evergreen(x,y,h,a):
        b.tube((x,y,.1),(x,y,h*.88),.192,bark,10,.048)
        for j in range(7):
            z=.275+j*.093
            reach=h*(.364-j*.035)
            count=9-j//2
            for k in range(count):
                az=a+2*pi*(k+.45*(j%2))/count+rng.uniform(-.15,.15)
                r=reach*rng.uniform(.72,1.04)
                x1,y1=x+r*.72*cos(az),y+r*.72*sin(az)
                z1=h*(z+rng.uniform(-.047,.023))
                b.tube((x,y,z1-.17),(x1,y1,z1),.051,bark,5,.017)
                spray(x1,y1,z1,r*.50,.14*h,az,leaf[rng.randrange(2)+int(j>4)])
                if j<5:
                    for sign in (-1,1):
                        spray(x1+r*.24*cos(az+sign),y1+r*.24*sin(az+sign),
                              z1+rng.random()*.33,r*.29,.087*h,az,leaf[rng.randrange(3)])
        spray(x,y,h*.85,h*.098,h*.16,a,leaf[1])
    for s in (-1,1):
        # Bed bounds stay within the inner ellipse, clear of both mouths.
        pts=[(10.,243.3),(14.,243.3),(22.,244.),(29.,245.6),
             (35.,247.8),(39.,250.1),(40.,252.48),(10.,252.48)]
        loop=[(s*x,y,.159) for x,y in pts]
        facing(b,loop,soil)
        for p,q in zip(loop,loop[1:]+loop[:1]):
            b.line(p[:2],q[:2],.187,.198,plinth)
            wall(b,p[:2],q[:2],(.04,.04),(.187,.187),plinth)
        for i in range(45):
            x=10.5+.654*i
            spray(s*x,251.98,.323,rng.uniform(.42,.54),rng.uniform(.25,.34),i,leaves[int(rng.random()>.68)])
        for x,y,h in [(14.5,247.1,6.65),(21.,248.3,8.32),(26.8,248.6,6.59),(33.7,249.83,6.86)]:
            evergreen(s*x,y,h*rng.uniform(.92,1.08),rng.uniform(0,pi))
            guards.tube((s*x,y,.062),(s*x,y,1.83),.173,bark,8)
    finish(b)

def apply(root):
    expose_portico()
    forecourts()
    stone=mat('鼎新 · 细凿基座石材','aba08b',.79,0,'d4c6b2',2.7,.011)
    cap=mat('鼎新 · 浅米色石材压顶','cbbfa6',.7,0,'f1e1c8',3.,.008)
    deck,arcs,guards,detail=(Batch(k) for k in (DECK,ARC,WALL,ENTRY+'刻纹、压顶及阶边花坛'))
    stairs(deck,detail,guards,stone,cap)
    ramps(arcs,detail,guards,stone,cap)
    gardens_south(guards)
    for b in (deck,arcs,guards,detail):finish(b)
    bpy.context.view_layer.update()
    print('Dingxin: 2 x 22 risers, 2 quarter-elliptical drives, south plaza, flag-court planter mosaics')
