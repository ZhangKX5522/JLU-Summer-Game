"""North Village vertical datum. Keep detail heights in the original survey.
1 m grid, local Blender XY, elevations in metres relative to the sports field.
"""
import numpy as np
import zlib,json
from pathlib import Path
WILLOWS=json.loads((Path(__file__).resolve().parents[1]/'game/street/willows.txt').read_text())

def smooth(t):
    t=np.clip(t,0.,1.)
    return t*t*(3-2*t)

def bench(x,y,x0,x1,y0,y1,w,d):
    return smooth(np.minimum(x-x0+w,x1+w-x)/w)*smooth(np.minimum(y-y0+d,y1+d-y)/d)

def ramp(y,a,b):
    # Integrate a trapezoidal slope. The crest and toe are tangent to
    # level ground, with no steep peak in the middle of a long approach.
    t=np.clip((y-a)/(b-a),0.,1.)
    w=.14
    return np.where(t<w,t*t/(2*w),np.where(t>1-w,1-w-(1-t)**2/(2*w),t-w/2))/(1-w)

# Site levels estimated from the sequence of banks, stair flights and courts
# visible in the campus plan.  All dimensions use local metres, not GPS height.
CREST=7.8
COURT=.8
WING=1.68
DECK=COURT+.074
COUNT=5


def flights():
    """Origin at fence gate, outward axis, first riser, tread, toe, outer edge."""
    from court_layout import position, SMALL, BASKETBALL
    from math import sin, cos
    # The west entrance runs across the slope from Tuqiang Road. A separate
    # path curves around the stair on the southern side for two-wheel traffic.
    x,y=position(SMALL,SMALL[2],0)
    yield (x,y),(1.,0.),-265.-x,.56,.127,-254.8-x
    for court,u,toe,end in [(SMALL,0.,5.55,6.56),
                            (BASKETBALL,-20.,2.54,3.00),
                            (BASKETBALL,20.,2.81,3.34)]:
        g=position(court,u,court[3])
        n=(-sin(court[-1]),cos(court[-1]))
        yield g,n,toe,.315 if u<0 else .338,.182,end


def shape_bank(south,x,y):
    # Recess the soil below each flight. The fixed starts and ends on the
    # verge stay level. Keep a shallow sub-base under the stone toe lands.
    for g,n,d,tread,h,end in flights():
        if n[1]==0:continue
        a=(x-g[0])*n[0]+(y-g[1])*n[1]
        u=(x-g[0])*n[1]-(y-g[1])*n[0]
        inner=d-4*tread
        rise=(DECK-h)/COUNT
        base=np.clip(h+.50*rise+(d-a)*rise/tread-.175,0.,COURT)
        base=np.where(a<inner-.30,COURT,base)
        base*=smooth((end-.57-a)/.51)
        mask=smooth((3.6-abs(u))/1.3)*smooth((a+1.5))
        mask*=smooth((end+.34-a)/.65)
        south+=mask*(base-south)
    return south


def court_shelf(x,y):
    """Upper court apron bounded on the south by the Mingzhi road verge.

    Keep road formation independent of the fence angle: the separation
    between the two varies from 2 to 10 m along this frontage.
    """
    road=np.interp(-x,[265.4,427.3,483.,534.],[594.3,623.5,632.,642.])
    setback=(road-y)*.985
    south=np.clip((setback-7.88)/1.26,0.,1.)
    # Western steps, with a parallel graded approach on their south side.
    track=smooth((y-570.)/3.)
    west=np.clip((-265.-x+8.*track)/(3.+11.*track),0.,1.)
    east=1.-ramp(-x,509.,561.)
    return COURT*south*west*east


def relief(x,y):
    # Upper lawn and the pond at its far end.  The transverse slope eases
    # away from the pool before the path reaches the road beside Qing Lake.
    garden=CREST-2.28*ramp(y,309,451)-5.52*ramp(y,500,561)
    avenue=CREST-1.61*ramp(y,313,430)-6.19*ramp(y,430,561)
    z=garden+(avenue-garden)*smooth((np.abs(x)-89)/46)
    # Li Siguang is a single pad, as are the two blocks immediately north.
    # Keep the foundations at each end of a long building at the same level.
    lisi=CREST-.55*ramp(y,314,332)-7.25*ramp(y,501,564)
    z+=(lisi-z)*smooth((x-124)/44)
    z+=.82*ramp(y,501,561)*smooth((x+19)/43)*smooth((167-x)/23)
    for u,v in WILLOWS:
        h=CREST-2.28*ramp(v,309,451)
        z+=(h-z)*(1.-smooth((np.hypot(x-u,y-v)-3.7)/4.8))

    # The full northern dormitory block sits on the crest. The teaching
    # wing and the smaller annex interrupt the grassy slope at different
    # heights. Use the gaps between those buildings to make the transition.
    teaching=CREST-(CREST-WING)*ramp(y,439,488)
    annex=CREST-3.05*ramp(y,439,458)
    north=teaching+(annex-teaching)*smooth((x+301.)/24.)
    # The dorm service lane runs diagonally across the bank between these
    # two buildings. Give it its own descending profile so the turn never
    # sends a rider down into a dip and then back up out of it.
    axis=np.interp(y,[466.,495.,516.],[-292.,-291.,-281.])
    road=np.interp(y,[449.,466.,495.,516.],[6.95,4.49,4.21,3.99])
    branch=teaching+(road-teaching)*smooth((x+304.)/(axis+304.))
    branch+=(annex-road)*smooth((x-axis)/(-274.-axis))
    north+=(branch-north)*smooth((y-447.)/19.)
    # Flatten the adjoining low wings east of the teaching block. Taper
    # towards the outer edge of the model in the gap between roof rows.
    north+=(WING-north)*ramp(-x,396.,455.)
    boundary=np.minimum(619.,619.-.17*(y-409.))
    north*=1.-ramp(-x,boundary,boundary+7.)
    # The old map ended at the back of Beiyuan. Outside the wall the
    # extended boulevard descends over the full length of the block.
    # Ease back into the original grades before reaching the dormitories.
    avenue_grade=CREST*(1.-ramp(-x,375.,699.))
    north+=(avenue_grade-north)*(1.-smooth((y+34.)/36.))
    apron=court_shelf(x,y)
    bottom=531.-18.*smooth((x+301.)/24.)+8.*smooth((-x-516.)/26.)
    foot=555.-17.*smooth((-x-349.)/81.)+14.*smooth((-x-516.)/26.)
    south=north+(apron-north)*ramp(y,bottom,foot)
    south=shape_bank(south,x,y)
    # The one-metre border beyond each fence is part of its fixed footing.
    # Include all grid neighbours of the outline for bilinear floor queries.
    from court_layout import BASKETBALL,SMALL
    for cx,cy,w,d,a in (BASKETBALL,SMALL):
        u=(x-cx)*np.cos(a)+(y-cy)*np.sin(a)
        v=(y-cy)*np.cos(a)-(x-cx)*np.sin(a)
        south=np.where((abs(u)<w+1.28)&(abs(v)<d+1.16),COURT,south)
    z+=(south-z)*smooth((-x-149)/42)
    # Soften the shoulders outside the north and west campus boundaries.
    z*=smooth((448.-x)/146.)*smooth((y+128.)/39.)
    shore=bench(x,y,24,146,561,630,43,31)*smooth((170.-x)/18.)
    z+=shore*ramp(y,544,561)*(.82-z)
    # Return to the southern datum in the gap between the last boardwalk
    # and the first south-lake path. Clamping a nonzero last row would
    # carry the elevated lakeshore all the way to Jingxin on the ground mesh.
    z*=1.-smooth((y-628.)/13.)
    # The bridge is level across the channel. The bed steps down upstream.
    z*=1-bench(x,y,47,76,642,666,28,12)
    z*=1-bench(x,y,55,67,636,654,5,4)
    # Cut the channel only after shaping the two terraces. The deck and
    # causeway stay horizontal. The sill drops just before the lower pool.
    z-=.29*bench(x,y,57,65,629,638,1.5,2.)
    return z

Y,X=np.ogrid[-128:705,-704:449]
GRID=relief(X,Y).astype('<f')
assert not GRID[[0,-1],:].any() and not GRID[:,[0,-1]].any()

def write(root):
    (root/'game/world/grade.jlu').write_bytes(zlib.compress(GRID.tobytes(),9))

def elevation(p):
    x=np.clip(p[...,0]+704,0,1151.9999)
    y=np.clip(128-p[...,2],0,831.9999)
    i=x.astype('i')
    j=y.astype('i')
    u=x-i
    v=y-j
    return (GRID[j,i]*(1-u)+GRID[j,i+1]*u)*(1-v)+(GRID[j+1,i]*(1-u)+GRID[j+1,i+1]*u)*v

def lift(p):
    p[...,1]+=elevation(p)

def ground():
    # Replace the two 11.5 km ground triangles by a local mesh. Keep the
    # horizon skirt flat and keep the original stable material coordinates.
    # One-metre cells through the change of level at the sports courts.
    # A 6 x 4 m cell here would let the grass plane cut through the sidewalk.
    x,y=np.meshgrid(np.r_[-5910,-704:-634:6,-634:-592,-592:-550:6,-550:-238,-238:449:6,448,5590],
                    np.r_[-4980,-128:436:4,436:468:2,468:492:4,492:496,496:512:4,512:524:2,524:636,636:705:4,6520])
    p=np.stack((x,np.full_like(x,-.055,dtype=float),-y),-1).astype('f')
    idx=np.arange(x.size).reshape(x.shape)[:-1,:-1].ravel()
    w=x.shape[1]
    f=np.array([idx,idx+1,idx+w+1,idx,idx+w+1,idx+w]).T.reshape(-1,3)
    return p.reshape(-1,3)[f]

def fit(data):
    """Break long deck and pavement edges only where grade interpolation
    would lift their middles away from the ground. Preserve UVs and colours."""
    p=data[0]
    if p[...,0].max() < -704 or p[...,0].min()>448 or p[...,2].max() < -704:
        return [data]
    top=p[...,1].max(axis=1)
    wide=(np.ptp(p[...,0],axis=1)>3)|(np.ptp(p[...,2],axis=1)>3)
    area=(p[...,0].max(axis=1)>-704)&(p[...,0].min(axis=1)<448)&(p[...,2].max(axis=1)>-704)
    refine=wide&area&(top<.68)
    done=[]
    def put(chunk):
        points=chunk[0].copy()
        h=elevation(points)
        points[:,:,1]+=h
        normals=chunk[1]
        slope=(np.ptp(h,axis=1)>.0001)&(np.abs(normals[:,0,1])>.97)
        if slope.any():
            a,b,c=points[slope].transpose(1,0,2)
            n=np.cross(c-a,b-a)
            n/=np.maximum(1.e-8,np.linalg.norm(n,axis=1)[:,None])
            normals=normals.copy()
            normals[slope]=n[:,None,:]
        done.append((points,normals,*chunk[2:]))
    def sub(chunk,mask):
        return tuple(None if a is None else a[mask] for a in chunk)
    if not refine.any():
        put(data)
        return done
    if not refine.all():put(sub(data,~refine))
    chunk=sub(data,refine)
    for _ in range(16):
        p=chunk[0]
        q=p[:,[1,2,0]]
        h=elevation(p)
        deviation=np.abs(elevation((p+q)*.5)-(h+h[:,[1,2,0]])*.5)
        span=np.sum((q-p)**2,axis=-1)
        split=((deviation.max(1)>.00135)|(span.max(1)>24**2))&(span.max(1)>2.4**2)
        if not split.any():break
        if not split.all():put(sub(chunk,~split))
        # Split at the longest edge, not into four skinny triangles.
        idx=span[split].argmax(axis=1)
        order=(idx[:,None]+np.arange(3))%3
        def bisect(a):
            if a is None:return None
            u,v,w=a[split][np.arange(len(idx))[:,None],order].transpose(1,0,2)
            m=(u+v)*.5
            return np.stack([u,m,w,m,v,w],1).reshape(-1,3,a.shape[2])
        chunk=tuple(map(bisect,chunk))
    put(chunk)
    return done
